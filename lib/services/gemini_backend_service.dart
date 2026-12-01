import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;

import '../core/constants/app_config.dart';

/// Campos normalizados que devuelve el backend intermediario de análisis.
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

/// Envía fotos únicamente a un backend propio configurado, nunca a Gemini.
///
/// Contrato multipart `POST reports/analyze`: `image` es el archivo,
/// `location` y `context` son campos opcionales. Se espera un JSON con
/// `title`, `category`, `urgency` y `technicalDescription` de tipo string.
class GeminiBackendService {
  GeminiBackendService({
    Dio? dio,
    String? baseUrl,
    Duration connectTimeout = const Duration(seconds: 15),
    Duration receiveTimeout = const Duration(seconds: 45),
  }) : _baseUrl = baseUrl ?? AppConfig.geminiBackendBaseUrl,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: connectTimeout,
               receiveTimeout: receiveTimeout,
               sendTimeout: const Duration(seconds: 45),
               headers: const <String, String>{'Accept': 'application/json'},
               responseType: ResponseType.json,
             ),
           );

  final Dio _dio;
  final String _baseUrl;

  /// Envía una fotografía y contexto opcional y parsea una respuesta tipada.
  Future<GeminiAnalysisResult> analyzeImage({
    required String imagePath,
    String? location,
    String? context,
  }) async {
    final uri = _validateBackendBaseUrl();
    final imageFile = path.normalize(path.absolute(imagePath));
    if (!await File(imageFile).exists()) {
      throw const GeminiBackendException(
        'No se encontró la fotografía que se intenta analizar.',
      );
    }

    try {
      final multipart = await MultipartFile.fromFile(
        imageFile,
        filename: path.basename(imageFile),
      );
      final formFields = <String, Object>{
        'image': multipart,
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
        if (context != null && context.trim().isNotEmpty)
          'context': context.trim(),
      };
      final basePath = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
      final endpoint = uri.replace(
        path: '${basePath}reports/analyze',
        query: null,
        fragment: null,
      );
      final response = await _dio.post<Object?>(
        endpoint.toString(),
        data: FormData.fromMap(formFields),
        options: Options(
          contentType: Headers.multipartFormDataContentType,
          headers: <String, Object>{
            // Conserva cualquier configuración base del cliente y no añade
            // credenciales de un proveedor IA en el cliente móvil.
            'Accept': 'application/json',
          },
        ),
      );
      return _parseResponse(response.data);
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
        'El backend devolvió una respuesta JSON inválida.',
        cause: error,
      );
    }
  }

  Uri _validateBackendBaseUrl() {
    final uri = Uri.tryParse(_baseUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        uri.host.toLowerCase() == 'generativelanguage.googleapis.com') {
      throw const GeminiBackendException(
        'Configura una URL HTTP(S) de backend intermediario válida.',
      );
    }
    return uri;
  }

  GeminiAnalysisResult _parseResponse(Object? responseData) {
    Object? decoded = responseData;
    if (responseData is String) {
      decoded = jsonDecode(responseData);
    }
    if (decoded is! Map) {
      throw const GeminiBackendException(
        'El backend devolvió un JSON con estructura no válida.',
      );
    }

    final data = decoded['data'] is Map ? decoded['data'] as Map : decoded;
    String readRequiredString(String key, String displayName) {
      final value = data[key];
      if (value is! String || value.trim().isEmpty) {
        throw GeminiBackendException(
          'Falta el campo "$displayName" en la respuesta del backend.',
        );
      }
      return value.trim();
    }

    return GeminiAnalysisResult(
      suggestedTitle: readRequiredString('title', 'title'),
      category: readRequiredString('category', 'category'),
      urgency: readRequiredString('urgency', 'urgency'),
      technicalDescription: readRequiredString(
        'technicalDescription',
        'technicalDescription',
      ),
    );
  }

  String _describeDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'Se agotó el tiempo de conexión con el backend de análisis.';
      case DioExceptionType.sendTimeout:
        return 'Se agotó el tiempo al enviar la fotografía.';
      case DioExceptionType.receiveTimeout:
        return 'El backend tardó demasiado en responder.';
      case DioExceptionType.badResponse:
        return 'El backend rechazó la solicitud (HTTP ${error.response?.statusCode ?? 'desconocido'}).';
      case DioExceptionType.connectionError:
        return 'No se pudo conectar con el backend de análisis.';
      case DioExceptionType.cancel:
        return 'La solicitud al backend fue cancelada.';
      case DioExceptionType.badCertificate:
        return 'No se pudo verificar el certificado TLS del backend.';
      case DioExceptionType.transformTimeout:
        return 'Se agotó el tiempo al procesar la respuesta del backend.';
      case DioExceptionType.unknown:
        return 'Ocurrió un error de red al comunicarse con el backend.';
    }
  }
}

/// Error de comunicación o del contrato JSON del backend intermediario.
class GeminiBackendException implements Exception {
  const GeminiBackendException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'GeminiBackendException: $message';
}
