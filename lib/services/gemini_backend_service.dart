import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;

import '../core/constants/app_config.dart';

/// Campos normalizados que devuelve el análisis de Gemini.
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

/// Envía la fotografía y ubicación a la API de Gemini con respaldo automático.
class GeminiBackendService {
  GeminiBackendService({
    Dio? dio,
    String? apiKey,
    Duration connectTimeout = const Duration(seconds: 12),
    Duration receiveTimeout = const Duration(seconds: 25),
  }) : _apiKey = apiKey ?? AppConfig.geminiApiKey,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: connectTimeout,
               receiveTimeout: receiveTimeout,
               sendTimeout: const Duration(seconds: 25),
               headers: const <String, String>{
                 'Content-Type': 'application/json',
                 'Accept': 'application/json',
               },
               responseType: ResponseType.json,
             ),
           );

  final Dio _dio;
  final String _apiKey;

  /// Lista de modelos ordenados por menor latencia y disponibilidad gratuita.
  static const List<String> _models = <String>[
    'gemini-2.5-flash-lite',
    'gemini-2.5-flash',
    'gemini-3.8-flash',
  ];

  Future<GeminiAnalysisResult> analyzeImage({
    required String imagePath,
    String? location,
    String? context,
  }) async {
    final cleanKey = _apiKey.trim();
    if (cleanKey.isEmpty) {
      throw const GeminiBackendException(
        'Falta configurar GEMINI_API_KEY al ejecutar la aplicación.',
      );
    }

    final imageFile = File(path.normalize(path.absolute(imagePath)));
    if (!await imageFile.exists()) {
      throw const GeminiBackendException(
        'No se encontró la fotografía que se intenta analizar.',
      );
    }

    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      final mimeType = _resolveMimeType(imageFile.path);

      final prompt =
          '''
Eres un asistente técnico de mantenimiento universitario (UCB).
Analiza la fotografía adjunta y diagnostica el problema o incidencia visible.
Ubicación reportada: ${location?.trim().isNotEmpty == true ? location!.trim() : 'No especificada'}.
Contexto adicional: ${context?.trim().isNotEmpty == true ? context!.trim() : 'Reporte de estudiante'}.

Responde ÚNICAMENTE con un objeto JSON válido con estas 4 claves exactas en español:
- "title": título corto y claro del problema (máximo 60 caracteres).
- "category": exactamente una de estas opciones: "Infraestructura", "Eléctrico", "Limpieza", "Mobiliario", "Equipos/TI", "Seguridad", "Otro".
- "urgency": exactamente una de estas opciones: "BAJA", "MEDIA", "ALTA", "CRITICA".
- "technicalDescription": descripción técnica breve y objetiva de lo que se observa y la acción recomendada (2 a 3 oraciones).
''';

      DioException? lastTransientError;

      for (int i = 0; i < _models.length; i++) {
        final model = _models[i];
        final url =
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$cleanKey';

        final generationConfig = <String, Object>{
          'responseMimeType': 'application/json',
          'temperature': 0.2,
        };

        // Desactiva el razonamiento interno en modelos 2.5 para responder en 2-3 segundos.
        if (model.startsWith('gemini-2.5')) {
          generationConfig['thinkingConfig'] = <String, Object>{
            'thinkingBudget': 0,
          };
        }

        final requestBody = <String, Object>{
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
          'generationConfig': generationConfig,
        };

        try {
          final response = await _dio.post<Object?>(url, data: requestBody);
          return _parseGeminiResponse(response.data);
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          final isTimeout =
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.connectionTimeout;
          final isRetryable =
              isTimeout || status == 503 || status == 429 || status == 404;
          if (isRetryable && i < _models.length - 1) {
            lastTransientError = error;
            await Future<void>.delayed(const Duration(milliseconds: 500));
            continue;
          }
          rethrow;
        }
      }

      if (lastTransientError != null) {
        throw lastTransientError;
      }
      throw const GeminiBackendException(
        'No se pudo obtener respuesta de ningún modelo disponible.',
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
        'La IA no devolvió ningún resultado para esta imagen.',
      );
    }

    final content = (candidates.first as Map)['content'];
    final parts = content is Map ? content['parts'] : null;
    final rawText = (parts is List && parts.isNotEmpty)
        ? (parts.first as Map)['text']
        : null;

    if (rawText is! String || rawText.trim().isEmpty) {
      throw const GeminiBackendException('La IA devolvió una respuesta vacía.');
    }

    final cleanJson = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final parsed = jsonDecode(cleanJson);
    if (parsed is! Map) {
      throw const GeminiBackendException(
        'El JSON generado por la IA no tiene la estructura esperada.',
      );
    }

    String readRequiredString(String key) {
      final value = parsed[key];
      if (value is! String || value.trim().isEmpty) {
        throw GeminiBackendException(
          'Falta el campo "$key" en el diagnóstico de la IA.',
        );
      }
      return value.trim();
    }

    return GeminiAnalysisResult(
      suggestedTitle: readRequiredString('title'),
      category: readRequiredString('category'),
      urgency: readRequiredString('urgency'),
      technicalDescription: readRequiredString('technicalDescription'),
    );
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
    if (status == 400 || status == 403) {
      return 'La clave de acceso a la IA no es válida o no tiene permisos.';
    }
    if (status == 404) {
      return 'El modelo de IA configurado no está disponible actualmente.';
    }
    if (status == 429) {
      return 'Se alcanzó el límite de consultas por minuto. Intenta de nuevo en unos segundos.';
    }
    if (status == 503) {
      return 'El servicio de IA tiene alta demanda en este momento. Intenta de nuevo en unos segundos.';
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'Se agotó el tiempo de conexión con el servicio de IA.';
      case DioExceptionType.sendTimeout:
        return 'Se agotó el tiempo al subir la fotografía.';
      case DioExceptionType.receiveTimeout:
        return 'La IA tardó demasiado en analizar la imagen.';
      case DioExceptionType.badResponse:
        return 'El servicio de IA no pudo procesar la solicitud (código ${status ?? 'desconocido'}).';
      case DioExceptionType.connectionError:
        return 'Sin conexión a internet para analizar la fotografía.';
      case DioExceptionType.cancel:
        return 'El análisis fue cancelado.';
      case DioExceptionType.badCertificate:
        return 'Error de seguridad al conectar con el servidor de IA.';
      case DioExceptionType.transformTimeout:
        return 'Tiempo agotado al procesar la respuesta.';
      case DioExceptionType.unknown:
        return 'Error de red al comunicarse con el servicio de IA.';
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
