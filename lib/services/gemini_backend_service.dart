import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;

import '../core/constants/app_config.dart';
import '../core/constants/report_constants.dart';

/// Un diagnóstico posible para la foto.
///
/// El primero que devuelve Gemini es el más probable; [alternatives] trae
/// otras interpretaciones para que el usuario elija si la IA se equivocó.
class GeminiAnalysisResult {
  const GeminiAnalysisResult({
    required this.suggestedTitle,
    required this.category,
    required this.urgency,
    required this.technicalDescription,
    this.alternatives = const <GeminiAnalysisResult>[],
  });

  final String suggestedTitle;
  final String category;
  final String urgency;
  final String technicalDescription;
  final List<GeminiAnalysisResult> alternatives;

  /// Diagnóstico principal seguido de sus alternativas.
  List<GeminiAnalysisResult> get allOptions => <GeminiAnalysisResult>[
    this,
    ...alternatives,
  ];
}

class GeminiBackendService {
  GeminiBackendService({
    Dio? dio,
    String? apiKey,
    Duration connectTimeout = const Duration(seconds: 10),
    Duration receiveTimeout = const Duration(seconds: 30),
  }) : _apiKey = apiKey ?? AppConfig.geminiApiKey,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: connectTimeout,
               receiveTimeout: receiveTimeout,
               sendTimeout: const Duration(seconds: 30),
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

  /// Modelos distintos que se prueban como máximo si Gemini está saturado.
  static const int maxModelAttempts = 3;

  /// Tiempo total tras el cual ya no se prueba otro modelo.
  static const Duration maxTotalWait = Duration(seconds: 45);

  /// Cantidad máxima de diagnósticos alternativos que se muestran.
  static const int maxAlternatives = 2;

  static const List<String> campusCategories = ReportCategories.values;

  Future<List<String>> _obtenerModelosActivos(String key) async {
    if (_cachedModels != null && _cachedModels!.isNotEmpty) {
      return _cachedModels!;
    }

    const urlModelos = 'https://generativelanguage.googleapis.com/v1beta/models';
    final res = await _dio.get<Object?>(
      urlModelos,
      options: _authOptions(key),
    );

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
              !nombre.contains('image') &&
              !nombre.contains('tts') &&
              !nombre.contains('audio') &&
              !nombre.contains('live') &&
              !nombre.contains('robotics') &&
              !nombre.contains('computer-use');
        })
        .map((m) => m['name'].toString().replaceFirst('models/', ''))
        .toList();

    if (compatibles.isEmpty) {
      throw const GeminiBackendException(
        'No se encontraron modelos Gemini activos para esta clave.',
      );
    }

    // Primero los modelos más nuevos (los proyectos nuevos no siempre tienen
    // acceso a versiones viejas); dentro de una versión, flash antes que
    // flash-lite y que pro.
    compatibles.sort((a, b) {
      final byVersion = _modelVersion(b).compareTo(_modelVersion(a));
      if (byVersion != 0) return byVersion;
      return _modelTier(a).compareTo(_modelTier(b));
    });

    _cachedModels = compatibles;
    return compatibles;
  }

  /// La clave va en el encabezado `x-goog-api-key`, como indica la
  /// documentación oficial. Funciona con claves `AIza...` y con las nuevas
  /// claves de autenticación `AQ....` que genera AI Studio.
  Options _authOptions(String key) =>
      Options(headers: <String, String>{'x-goog-api-key': key});

  /// Extrae la versión del nombre del modelo, ej. `gemini-2.5-flash` → 2.5.
  static double _modelVersion(String model) {
    final match = RegExp(r'gemini-(\d+(?:\.\d+)?)').firstMatch(model);
    return double.tryParse(match?.group(1) ?? '') ?? 0;
  }

  static int _modelTier(String model) {
    if (model.contains('preview') || model.contains('exp')) return 3;
    if (model.contains('flash-lite')) return 1;
    if (model.contains('flash')) return 0;
    return 2;
  }

  Future<GeminiAnalysisResult> analyzeImage({
    required String imagePath,
    String? location,
    String? context,
    String? userHint,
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
      final cleanHint = userHint?.trim() ?? '';
      final hintSection = cleanHint.isEmpty
          ? ''
          : '''

IMPORTANTE: el usuario indicó que un análisis anterior fue incorrecto y aclara:
"$cleanHint"
Prioriza esa aclaración al elegir el diagnóstico principal, siempre que sea
coherente con lo que se ve en la foto.
''';

      final prompt =
          '''
Eres un inspector técnico de mantenimiento de la universidad (UCB). Analiza la fotografía adjunta (Ubicación: $cleanLocation).
$hintSection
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
  "technicalDescription": "descripción técnica breve de lo observado y acción recomendada (2 a 3 oraciones)",
  "alternatives": [
    {
      "title": "otro problema que también podría verse en la foto",
      "category": "una de las 10 categorías",
      "urgency": "BAJA, MEDIA, ALTA o CRITICA",
      "technicalDescription": "descripción técnica breve"
    }
  ]
}

En "alternatives" incluye hasta 2 interpretaciones DISTINTAS del diagnóstico
principal (otro objeto dañado visible, otra causa posible u otra categoría).
Ordénalas de más a menos probable. Si isValidIncident es false, deja la lista
vacía.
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
          'maxOutputTokens': 4096,
          'responseMimeType': 'application/json',
        },
      };

      DioException? lastTransientError;
      final maxIntentos = modelos.length > maxModelAttempts
          ? maxModelAttempts
          : modelos.length;
      final stopwatch = Stopwatch()..start();

      for (int i = 0; i < maxIntentos; i++) {
        final modeloActual = modelos[i];
        final url =
            'https://generativelanguage.googleapis.com/v1beta/models/$modeloActual:generateContent';

        try {
          final response = await _dio.post<Object?>(
            url,
            data: payload,
            options: _authOptions(cleanKey),
          );
          return _parseGeminiResponse(response.data);
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          // Solo se prueba otro modelo si este respondió rápido que está
          // saturado o no existe. Un timeout o falta de internet se informa
          // de inmediato: reintentar solo haría esperar más al usuario.
          final isRetryable =
              status == 503 || status == 429 || status == 404 || status == 403;
          final hasTimeLeft = stopwatch.elapsed < maxTotalWait;

          if (isRetryable && hasTimeLeft && i < maxIntentos - 1) {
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

    final mainTitle = readField('title');
    return GeminiAnalysisResult(
      suggestedTitle: mainTitle,
      category: _normalizeCategory(readField('category')),
      urgency: _normalizeUrgency(readField('urgency')),
      technicalDescription: readField('technicalDescription'),
      alternatives: _parseAlternatives(parsed['alternatives'], mainTitle),
    );
  }

  /// Las alternativas son opcionales: se descartan las incompletas o
  /// repetidas en vez de fallar todo el análisis.
  List<GeminiAnalysisResult> _parseAlternatives(
    Object? raw,
    String mainTitle,
  ) {
    if (raw is! List) return const <GeminiAnalysisResult>[];

    final seenTitles = <String>{mainTitle.toLowerCase()};
    final options = <GeminiAnalysisResult>[];
    for (final item in raw) {
      if (item is! Map) continue;
      String? field(String key) {
        final value = item[key];
        return value is String && value.trim().isNotEmpty
            ? value.trim()
            : null;
      }

      final title = field('title');
      final category = field('category');
      final urgency = field('urgency');
      final description = field('technicalDescription');
      if (title == null ||
          category == null ||
          urgency == null ||
          description == null ||
          !seenTitles.add(title.toLowerCase())) {
        continue;
      }
      options.add(
        GeminiAnalysisResult(
          suggestedTitle: title,
          category: _normalizeCategory(category),
          urgency: _normalizeUrgency(urgency),
          technicalDescription: description,
        ),
      );
      if (options.length == maxAlternatives) break;
    }
    return List<GeminiAnalysisResult>.unmodifiable(options);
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

    if (status == 401 || status == 403) {
      return 'La clave de Gemini fue rechazada ($status). Revisa que '
          'GEMINI_API_KEY en env.json esté completa y vuelve a compilar.'
          '${apiMsg.isNotEmpty ? '\n$apiMsg' : ''}';
    }
    if (status == 400) {
      return 'Gemini rechazó la solicitud (400). '
          '${apiMsg.isNotEmpty ? apiMsg : 'Intenta con otra foto.'}';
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
