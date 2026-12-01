import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/services/gemini_backend_service.dart';

void main() {
  group('GeminiBackendService', () {
    test('envía multipart al backend y parsea el resultado tipado', () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'campus-pulse-ai-',
      );
      addTearDown(() => temporaryDirectory.delete(recursive: true));
      final image = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}report.jpg',
      );
      await image.writeAsBytes(<int>[1, 2, 3]);

      final adapter = _StubAdapter(
        responseBody:
            '{"data":{"title":"Fuga de agua","category":"INFRAESTRUCTURA",'
            '"urgency":"ALTA","technicalDescription":"Tubería con filtración."}}',
      );
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));
      final service = GeminiBackendService(
        dio: dio,
        baseUrl: 'https://backend.example.test/api',
      );

      final result = await service.analyzeImage(
        imagePath: image.path,
        location: 'Edificio B',
      );

      expect(result.suggestedTitle, 'Fuga de agua');
      expect(result.category, 'INFRAESTRUCTURA');
      expect(result.urgency, 'ALTA');
      expect(result.technicalDescription, 'Tubería con filtración.');
      expect(adapter.lastRequest?.method, 'POST');
      expect(
        adapter.lastRequest?.path,
        'https://backend.example.test/api/reports/analyze',
      );
      expect(
        adapter.lastRequest?.headers[Headers.contentTypeHeader],
        startsWith('multipart/form-data'),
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

      final adapter = _StubAdapter(
        responseBody: '{"title":"Reporte sin los demás campos"}',
      );
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));
      final service = GeminiBackendService(
        dio: dio,
        baseUrl: 'https://backend.example.test',
      );

      await expectLater(
        service.analyzeImage(imagePath: image.path),
        throwsA(isA<GeminiBackendException>()),
      );
    });

    test('no permite configurar el endpoint directo de Google', () async {
      final service = GeminiBackendService(
        baseUrl: 'https://generativelanguage.googleapis.com',
      );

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

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return ResponseBody.fromString(
      responseBody,
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
