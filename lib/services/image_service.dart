import 'dart:io';

import 'package:image_picker/image_picker.dart';

import '../data/local_storage/image_local_storage.dart';

class ImageService {
  ImageService(this._localStorage, {ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImageLocalStorage _localStorage;
  final ImagePicker _imagePicker;

  Future<String?> captureAndSave() => _pickAndSave(ImageSource.camera);
  Future<String?> selectAndSaveFromGallery() =>
      _pickAndSave(ImageSource.gallery);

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

  Future<bool> imageExists(String imagePath) =>
      _localStorage.imageExists(imagePath);

  Future<bool> deleteImage(String? imagePath) =>
      _localStorage.deleteImage(imagePath);
}
