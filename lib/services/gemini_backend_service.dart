import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;

import '../core/constants/app_config.dart';
import '../core/constants/report_constants.dart';

class GeminiAnalysisResult {
  const GeminiAnalysisResult({
    required this.suggestedTitle,
    required this.category,
    required this.urgency,
    required this.technicalDescription,
  });

  final String suggestedTitle;
  final String category;
  final String urgency;
  final String technicalDescription;
}

class GeminiBackendService {
  GeminiBackendService({
    Dio? dio,
    String? apiKey,
    Duration connectTimeout = const Duration(seconds: 15),
    Duration receiveTimeout = const Duration(seconds: 35),
  }) : _apiKey = apiKey ?? AppConfig.geminiApiKey,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: connectTimeout,
               receiveTimeout: receiveTimeout,
               sendTimeout: const Duration(seconds: 35),
               headers: const <String, String>{
                 'Content-Type': 'application/json',
                 'Accept': 'application/json',
               },
               responseType: ResponseType.json,
             ),
           );

  final Dio _dio;
  final String _apiKey;

  List<String>? _cachedModels;

  static const List<String> campusCategories = ReportCategories.values;

  Future<List<String>> _obtenerModelosActivos(String key) async {
    if (_cachedModels != null && _cachedModels!.isNotEmpty) {
      return _cachedModels!;
    }

    final urlModelos =
        'https://generativelanguage.googleapis.com/v1beta/models?key=$key';
    final res = await _dio.get<Object?>(urlModelos);

    final body = res.data is String ? jsonDecode(res.data as String) : res.data;
    if (body is! Map) {
      throw const GeminiBackendException(
        'No se pudo leer la lista de modelos activos de tu API Key.',
      );
    }

    final listaRaw = (body['models'] as List?) ?? <Object?>[];
    final compatibles = listaRaw
        .whereType<Map<dynamic, dynamic>>()
        .where((m) {
          final metodos = List<String>.from(
            (m['supportedGenerationMethods'] as List?) ?? <String>[],
          );
          final nombre = m['name']?.toString() ?? '';
          return metodos.contains('generateContent') &&
              nombre.contains('gemini') &&
              !nombre.contains('vision') &&
              !nombre.contains('embedding') &&
              !nombre.contains('thinking') &&
              !nombre.contains('image');
        })
        .map((m) => m['name'].toString().replaceFirst('models/', ''))
        .toList();

    if (compatibles.isEmpty) {
      throw const GeminiBackendException(
        'No se encontraron modelos Gemini activos para esta clave.',
      );
    }

    compatibles.sort((a, b) {
      int score(String m) {
        if (m.contains('flash-lite')) return 0;
        if (m.contains('2.5-flash')) return 1;
        if (m.contains('flash')) return 2;
        return 3;
      }

      return score(a).compareTo(score(b));
    });

    _cachedModels = compatibles;
    return compatibles;
  }

  Future<GeminiAnalysisResult> analyzeImage({
    required String imagePath,
    String? location,
    String? context,
  }) async {
    final cleanKey = _apiKey.trim();
    if (cleanKey.isEmpty) {
      throw const GeminiBackendException(
        'Falta GEMINI_API_KEY. Cópiala en env.json y ejecuta con '
        '--dart-define-from-file=env.json.',
      );
    }

    final imageFile = File(path.normalize(path.absolute(imagePath)));
    if (!await imageFile.exists()) {
      throw const GeminiBackendException(
        'No se encontró la fotografía que se intenta analizar.',
      );
    }

    try {
      final modelos = await _obtenerModelosActivos(cleanKey);

      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      final mimeType = _resolveMimeType(imageFile.path);
      final cleanLocation = location?.trim().isNotEmpty == true
          ? location!.trim()
          : 'No especificada';

      final prompt =
          '''
Eres un inspector técnico de mantenimiento de la universidad (UCB). Analiza la fotografía adjunta (Ubicación: $cleanLocation).

Reglas estrictas de validación:
1. Evalúa si la imagen muestra un problema real de mantenimiento, daño físico, falla o riesgo dentro de un campus universitario que encaje en una de estas 10 categorías:
   - Infraestructura (grietas, paredes, techos, pisos, filtraciones, pintura dañada)
   - Eléctrico e Iluminación (cables sueltos/expuestos, tomacorrientes rotos, lámparas o tubos LED dañados/caídos)
   - Plomería / Agua (fugas, grifos goteando, inodoros o lavamanos rotos, charcos por tuberías)
   - Mobiliario (pupitres, sillas, escritorios o pizarras rotas, rayadas o inestables)
   - Equipos / TI (proyectores dañados, monitores rotos, cables de red arrancados en laboratorios)
   - Cerraduras y Ventanas (chapas rotas, puertas descuadradas, vidrios rajados o rotos, persianas caídas)
   - Climatización / Ventilación (aires acondicionados dañados o goteando, ventiladores rotos, rejillas dañadas)
   - Limpieza (basura acumulada, derrames en pisos, baños sucios, grafitis)
   - Áreas Verdes (ramas caídas, jardines descuidados, bancas exteriores dañadas, problemas de riego)
   - Seguridad y Accesibilidad (extintores vencidos o caídos, señalética rota, barandas sueltas, rampas obstruidas o dañadas)
2. Si la imagen muestra personas, selfies, mascotas, comida, cuadernos, objetos personales, capturas de pantalla, memes, o una instalación limpia y en buen estado SIN ningún daño o problema visible, debes responder con "isValidIncident": false.

Responde SOLO con un JSON válido (sin markdown ni texto extra) con estas claves exactas en español:
{
  "isValidIncident": true o false,
  "rejectionReason": "si isValidIncident es false, escribe un mensaje claro y breve para el usuario indicando que no se detecta ningún daño ni problema de mantenimiento en la imagen (ej. 'En esta imagen no se detecta ningún daño o problema de mantenimiento del campus.'); si es true, deja cadena vacía",
  "title": "título corto y claro del problema (máx 60 caracteres)",
  "category": "exactamente una de las 10 categorías listadas arriba",
  "urgency": "una de: BAJA, MEDIA, ALTA, CRITICA",
  "technicalDescription": "descripción técnica breve de lo observado y acción recomendada (2 a 3 oraciones)"
}
''';

      final payload = <String, Object>{
        'contents': <Object>[
          <String, Object>{
            'parts': <Object>[
              <String, Object>{'text': prompt},
              <String, Object>{
                'inline_data': <String, Object>{
                  'mime_type': mimeType,
                  'data': base64Image,
                },
              },
            ],
          },
        ],
        'generationConfig': <String, Object>{
          'temperature': 0.2,
          // Los modelos con "thinking" gastan tokens antes de responder; con
          // 512 la respuesta podía cortarse y llegar vacía o con JSON roto.
          'maxOutputTokens': 2048,
          'responseMimeType': 'application/json',
        },
      };

      DioException? lastTransientError;
      final maxIntentos = modelos.length > 4 ? 4 : modelos.length;

      for (int i = 0; i < maxIntentos; i++) {
        final modeloActual = modelos[i];
        final url =
            'https://generativelanguage.googleapis.com/v1beta/models/$modeloActual:generateContent?key=$cleanKey';

        try {
          final response = await _dio.post<Object?>(url, data: payload);
          return _parseGeminiResponse(response.data);
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          final isTimeout =
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.connectionTimeout;
          final isRetryable =
              isTimeout || status == 503 || status == 429 || status == 404;

          if (isRetryable && i < maxIntentos - 1) {
            lastTransientError = error;
            continue;
          }
          rethrow;
        }
      }

      if (lastTransientError != null) {
        throw lastTransientError;
      }
      throw const GeminiBackendException(
        'Ningún modelo disponible respondió a la solicitud.',
      );
    } on GeminiBackendException {
      rethrow;
    } on DioException catch (error) {
      throw GeminiBackendException(
        _describeDioError(error),
        statusCode: error.response?.statusCode,
        cause: error,
      );
    } on FileSystemException catch (error) {
      throw GeminiBackendException(
        'No se pudo leer la fotografía local.',
        cause: error,
      );
    } on FormatException catch (error) {
      throw GeminiBackendException(
        'La IA devolvió una respuesta con formato inválido.',
        cause: error,
      );
    }
  }

  GeminiAnalysisResult _parseGeminiResponse(Object? responseData) {
    Object? decoded = responseData;
    if (responseData is String) {
      decoded = jsonDecode(responseData);
    }
    if (decoded is! Map) {
      throw const GeminiBackendException(
        'Respuesta inesperada del servicio de IA.',
      );
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const GeminiBackendException(
        'El modelo no devolvió respuesta para esta imagen.',
      );
    }

    final content = (candidates.first as Map)['content'];
    final parts = content is Map ? content['parts'] : null;
    if (parts is! List || parts.isEmpty) {
      throw const GeminiBackendException('Respuesta vacía del modelo.');
    }

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map && part['text'] != null && part['thought'] != true) {
        buffer.write(part['text']);
      }
    }

    final rawText = buffer.toString().trim();
    if (rawText.isEmpty) {
      throw const GeminiBackendException('La IA devolvió un texto vacío.');
    }

    final cleanJson = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final parsed = jsonDecode(cleanJson);
    if (parsed is! Map) {
      throw const GeminiBackendException(
        'El JSON generado no tiene la estructura esperada.',
      );
    }

    // Validación de límite: rechaza imágenes sin daños o ajenas al campus
    final isValid = parsed['isValidIncident'];
    if (isValid == false || isValid?.toString().toLowerCase() == 'false') {
      final reason = parsed['rejectionReason']?.toString().trim();
      throw GeminiBackendException(
        (reason != null && reason.isNotEmpty) ? reason : 'En esta imagen no se detecta ningún daño ni problema de mantenimiento del campus.',
      );
    }

    String readField(String key) {
      final value = parsed[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      throw GeminiBackendException(
        'La IA no devolvió el campo "$key". Intenta analizar la foto otra vez.',
      );
    }

    return GeminiAnalysisResult(
      suggestedTitle: readField('title'),
      category: _normalizeCategory(readField('category')),
      urgency: _normalizeUrgency(readField('urgency')),
      technicalDescription: readField('technicalDescription'),
    );
  }

  String _normalizeCategory(String raw) {
    final lower = raw.toLowerCase().trim();
    for (final item in campusCategories) {
      if (item.toLowerCase() == lower) return item;
    }

    // Coincidencias por palabra clave cuando Gemini no devuelve el nombre
    // exacto. El orden importa: las más específicas van primero.
    const keywords = <String, List<String>>{
      ReportCategories.electrical: <String>['eléctr', 'electr', 'ilumin', 'luz'],
      ReportCategories.plumbing: <String>['plom', 'agua', 'fuga', 'tuber'],
      ReportCategories.climate: <String>['climat', 'ventil', 'aire acond'],
      ReportCategories.locksAndWindows: <String>[
        'cerrad',
        'ventana',
        'puerta',
        'chapa',
      ],
      ReportCategories.furniture: <String>['mobil', 'silla', 'pupitre', 'mesa'],
      ReportCategories.equipment: <String>[
        'equipo',
        'proyector',
        'computad',
        'monitor',
        '/ ti',
        ' ti ',
      ],
      ReportCategories.cleaning: <String>['limp', 'basura', 'suciedad'],
      ReportCategories.greenAreas: <String>['verde', 'jard', 'árbol', 'arbol'],
      ReportCategories.safety: <String>['segur', 'acces', 'extintor'],
    };
    final padded = ' $lower ';
    for (final entry in keywords.entries) {
      if (entry.value.any(padded.contains)) return entry.key;
    }
    return ReportCategories.infrastructure;
  }

  String _normalizeUrgency(String raw) {
    final upper = raw.toUpperCase();
    if (upper.contains('CRIT')) return 'CRITICA';
    if (upper.contains('ALT')) return 'ALTA';
    if (upper.contains('BAJ')) return 'BAJA';
    return 'MEDIA';
  }

  String _resolveMimeType(String filePath) {
    final ext = path.extension(filePath).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }

  String _describeDioError(DioException error) {
    final status = error.response?.statusCode;
    final apiMsg = (error.response?.data is Map)
        ? (error.response?.data['error']?['message']?.toString() ?? '')
        : '';

    if (status == 400 || status == 403) {
      return 'API Key rechazada ($status): ${apiMsg.isNotEmpty ? apiMsg : 'Verifica tus permisos.'}';
    }
    if (status == 429) {
      return 'Se alcanzó el límite de consultas por minuto. Intenta en unos segundos.';
    }
    if (status == 503) {
      return 'Los servidores de Gemini tienen alta demanda en este momento. Intenta de nuevo en unos segundos.';
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Tiempo de espera agotado. Revisa tu conexión a internet.';
      case DioExceptionType.connectionError:
        return 'Sin conexión a internet o DNS bloqueado en el dispositivo.';
      default:
        return 'Error del servicio de IA (${status ?? 'red'}). Intenta nuevamente.';
    }
  }
}

class GeminiBackendException implements Exception {
  const GeminiBackendException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'GeminiBackendException: $message';
}
