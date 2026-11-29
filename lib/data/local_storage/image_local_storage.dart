import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_config.dart';

/// Copia, verifica y elimina fotografías dentro del almacenamiento privado.
class ImageLocalStorage {
  ImageLocalStorage({this.rootDirectory});

  /// Directorio alternativo inyectable para pruebas; por defecto usa el privado.
  final Directory? rootDirectory;

  /// Copia una imagen seleccionada a la carpeta privada y devuelve su ruta.
  Future<String> savePickedImage(File sourceImage) async {
    if (!await sourceImage.exists()) {
      throw FileSystemException(
        'No se encontró la imagen seleccionada.',
        sourceImage.path,
      );
    }

    final imagesDirectory = await _imagesDirectory();
    await imagesDirectory.create(recursive: true);

    final extension = path.extension(sourceImage.path).toLowerCase();
    final safeExtension = _supportedExtensions.contains(extension)
        ? extension
        : '.img';
    final destinationPath = path.join(
      imagesDirectory.path,
      '${_createFileName()}$safeExtension',
    );
    final copiedFile = await sourceImage.copy(destinationPath);
    return copiedFile.path;
  }

  /// Indica si la ruta apunta a un archivo existente dentro del directorio privado.
  Future<bool> imageExists(String imagePath) async {
    final safePath = await _resolvePrivateImagePath(imagePath);
    if (safePath == null) return false;
    return File(safePath).exists();
  }

  /// Elimina solo el archivo indicado si está contenido en la carpeta privada.
  ///
  /// Devuelve false para rutas vacías, externas o que ya no existen. No elimina
  /// carpetas ni sigue enlaces simbólicos, evitando borrar datos ajenos a la app.
  Future<bool> deleteImage(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return false;

    final safePath = await _resolvePrivateImagePath(imagePath);
    if (safePath == null) return false;

    final entityType = await FileSystemEntity.type(
      safePath,
      followLinks: false,
    );
    if (entityType != FileSystemEntityType.file &&
        entityType != FileSystemEntityType.link) {
      return false;
    }

    await File(safePath).delete();
    return true;
  }

  Future<Directory> _imagesDirectory() async {
    final root = rootDirectory ?? await getApplicationSupportDirectory();
    return Directory(path.join(root.path, AppConfig.reportImagesDirectory));
  }

  /// Comprueba contención tras normalizar ambas rutas absolutas.
  Future<String?> _resolvePrivateImagePath(String candidatePath) async {
    final imagesDirectory = await _imagesDirectory();
    final rootPath = path.normalize(path.absolute(imagesDirectory.path));
    final candidate = path.normalize(path.absolute(candidatePath));
    if (!path.isWithin(rootPath, candidate)) return null;
    return candidate;
  }

  String _createFileName() {
    final random = Random.secure();
    return List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      growable: false,
    ).join();
  }

  static const Set<String> _supportedExtensions = <String>{
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
  };
}
