import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/services/gemini_backend_service.dart';

void main() {
  group('GeminiBackendService', () {
    test('envía la imagen a Gemini y parsea el resultado tipado', () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'campus-pulse-ai-',
      );
      addTearDown(() => temporaryDirectory.delete(recursive: true));
      final image = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}report.jpg',
      );
      await image.writeAsBytes(<int>[1, 2, 3]);

      final geminiPayload = jsonEncode(<String, Object>{
        'candidates': <Object>[
          <String, Object>{
            'content': <String, Object>{
              'parts': <Object>[
                <String, Object>{
                  'text': jsonEncode(<String, Object>{
                    'isValidIncident': true,
                    'title': 'Fuga de agua',
                    'category': 'Infraestructura',
                    'urgency': 'ALTA',
                    'technicalDescription': 'Tubería con filtración.',
                  }),
                },
              ],
            },
          },
        ],
      });

      final adapter = _StubAdapter(responseBody: geminiPayload);
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      final service = GeminiBackendService(
        dio: dio,
        apiKey: 'AIzaSyTestKey123',
      );

      final result = await service.analyzeImage(
        imagePath: image.path,
        location: 'Bloque B - Piso 2 - Baño',
      );

      expect(result.suggestedTitle, 'Fuga de agua');
      expect(result.category, 'Infraestructura');
      expect(result.urgency, 'ALTA');
      expect(result.technicalDescription, 'Tubería con filtración.');
      expect(adapter.lastRequest?.method, 'POST');
      expect(
        adapter.lastRequest?.uri.toString(),
        contains('generativelanguage.googleapis.com'),
      );
      expect(
        adapter.lastRequest?.uri.queryParameters['key'],
        'AIzaSyTestKey123',
      );
    });

    test('devuelve alternativas válidas y descarta repetidas o incompletas',
        () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'campus-pulse-ai-alt-',
      );
      addTearDown(() => temporaryDirectory.delete(recursive: true));
      final image = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}report.jpg',
      );
      await image.writeAsBytes(<int>[1, 2, 3]);

      final payload = jsonEncode(<String, Object>{
        'candidates': <Object>[
          <String, Object>{
            'content': <String, Object>{
              'parts': <Object>[
                <String, Object>{
                  'text': jsonEncode(<String, Object>{
                    'isValidIncident': true,
                    'title': 'Silla rota',
                    'category': 'Mobiliario',
                    'urgency': 'MEDIA',
                    'technicalDescription': 'Respaldo quebrado.',
                    'alternatives': <Object>[
                      <String, String>{
                        'title': 'Tomacorriente suelto',
                        'category': 'Eléctrico',
                        'urgency': 'ALTA',
                        'technicalDescription': 'Placa desprendida.',
                      },
                      <String, String>{
                        'title': 'Silla rota',
                        'category': 'Mobiliario',
                        'urgency': 'MEDIA',
                        'technicalDescription': 'Repetida.',
                      },
                      <String, String>{'title': 'Sin más campos'},
                      <String, String>{
                        'title': 'Piso manchado',
                        'category': 'Limpieza',
                        'urgency': 'BAJA',
                        'technicalDescription': 'Mancha en baldosas.',
                      },
                    ],
                  }),
                },
              ],
            },
          },
        ],
      });

      final adapter = _StubAdapter(responseBody: payload);
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));
      final service = GeminiBackendService(dio: dio, apiKey: 'AIzaSyTestKey123');

      final result = await service.analyzeImage(
        imagePath: image.path,
        userHint: 'el tomacorriente, no la silla',
      );

      expect(result.allOptions.map((o) => o.suggestedTitle), <String>[
        'Silla rota',
        'Tomacorriente suelto',
        'Piso manchado',
      ]);
      expect(result.alternatives.first.category, 'Eléctrico e Iluminación');
      expect(result.alternatives.first.urgency, 'ALTA');
      expect(
        adapter.lastRequestBody,
        contains('el tomacorriente, no la silla'),
      );
    });

    test('rechaza respuestas JSON sin los campos obligatorios', () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'campus-pulse-ai-invalid-',
      );
      addTearDown(() => temporaryDirectory.delete(recursive: true));
      final image = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}report.jpg',
      );
      await image.writeAsBytes(<int>[1]);

      final incompletePayload = jsonEncode(<String, Object>{
        'candidates': <Object>[
          <String, Object>{
            'content': <String, Object>{
              'parts': <Object>[
                <String, Object>{
                  'text': '{"title":"Reporte sin los demás campos"}',
                },
              ],
            },
          },
        ],
      });

      final adapter = _StubAdapter(responseBody: incompletePayload);
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      final service = GeminiBackendService(
        dio: dio,
        apiKey: 'AIzaSyTestKey123',
      );

      await expectLater(
        service.analyzeImage(imagePath: image.path),
        throwsA(isA<GeminiBackendException>()),
      );
    });

    test('rechaza la solicitud si no se configuró GEMINI_API_KEY', () async {
      final service = GeminiBackendService(apiKey: '');

      await expectLater(
        service.analyzeImage(imagePath: 'unused.jpg'),
        throwsA(isA<GeminiBackendException>()),
      );
    });
  });
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter({required this.responseBody});

  final String responseBody;
  RequestOptions? lastRequest;
  String? lastRequestBody;

  /// Respuesta simulada de GET /v1beta/models con un modelo compatible.
  static final String _modelsBody = jsonEncode(<String, Object>{
    'models': <Object>[
      <String, Object>{
        'name': 'models/gemini-test-flash',
        'supportedGenerationMethods': <String>['generateContent'],
      },
    ],
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    final isModelList = options.method == 'GET';
    if (!isModelList) {
      lastRequest = options;
      lastRequestBody = jsonEncode(options.data);
    }
    return ResponseBody.fromString(
      isModelList ? _modelsBody : responseBody,
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
