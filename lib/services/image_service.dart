import 'dart:io';

import 'package:image_picker/image_picker.dart';

import '../data/local_storage/image_local_storage.dart';

/// Conecta selección de cámara/galería con el almacenamiento privado de Fase 1.
class ImageService {
  ImageService(this._localStorage, {ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImageLocalStorage _localStorage;
  final ImagePicker _imagePicker;

  /// Abre cámara y guarda la foto; devuelve null si el usuario cancela.
  Future<String?> captureAndSave() => _pickAndSave(ImageSource.camera);

  /// Abre galería y guarda la foto; devuelve null si el usuario cancela.
  Future<String?> selectAndSaveFromGallery() =>
      _pickAndSave(ImageSource.gallery);

  /// Comprueba la cancelación antes de acceder al archivo temporal del picker.
  Future<String?> _pickAndSave(ImageSource source) async {
    final selectedImage = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 75,
    );
    if (selectedImage == null) return null;

    return _localStorage.savePickedImage(File(selectedImage.path));
  }

  /// Informa si la fotografía privada vinculada al reporte sigue disponible.
  Future<bool> imageExists(String imagePath) =>
      _localStorage.imageExists(imagePath);

  /// Elimina físicamente solo una foto que pertenece al almacenamiento privado.
  Future<bool> deleteImage(String? imagePath) =>
      _localStorage.deleteImage(imagePath);
}
