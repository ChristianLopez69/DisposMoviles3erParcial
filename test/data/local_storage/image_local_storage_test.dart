import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/data/local_storage/image_local_storage.dart';

void main() {
  test(
    'copia en almacenamiento privado y rechaza rutas externas al borrar',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'campus-pulse-test-',
      );
      addTearDown(() => temporaryDirectory.delete(recursive: true));

      final source = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}source.jpg',
      );
      await source.writeAsBytes(<int>[1, 2, 3]);
      final storage = ImageLocalStorage(rootDirectory: temporaryDirectory);

      final savedPath = await storage.savePickedImage(source);

      expect(await storage.imageExists(savedPath), isTrue);
      expect(await storage.deleteImage(source.path), isFalse);
      expect(await storage.deleteImage(savedPath), isTrue);
      expect(await storage.imageExists(savedPath), isFalse);
    },
  );
}
