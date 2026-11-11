import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Almacenamiento local de clases.
/// Los datos se guardan como JSON en las preferencias de la aplicación.
class ClassStorageService {
  static const String _storageKey = 'miagenda_classes_v1';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<List<Map<String, dynamic>>> loadClasses() async {
    final String? json = await _preferences.getString(_storageKey);

    if (json == null || json.trim().isEmpty) {
      return <Map<String, dynamic>>[];
    }

    final dynamic decoded = jsonDecode(json);
    if (decoded is! List) {
      throw const FormatException('El almacenamiento de clases no tiene un formato válido.');
    }

    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> saveClasses(List<Map<String, dynamic>> classes) async {
    await _preferences.setString(_storageKey, jsonEncode(classes));
  }

  /// Copia la imagen seleccionada a una carpeta persistente de la aplicación.
  /// ImagePicker puede devolver rutas temporales; por eso no guardamos esa ruta.
  Future<String> saveImage(File source) async {
    final Directory documents = await getApplicationDocumentsDirectory();
    final Directory imageDirectory = Directory(
      '${documents.path}${Platform.pathSeparator}class_images',
    );
    await imageDirectory.create(recursive: true);

    final int dot = source.path.lastIndexOf('.');
    final int separator = source.path.lastIndexOf(Platform.pathSeparator);
    final String extension =
        dot > separator ? source.path.substring(dot) : '.jpg';

    final File destination = File(
      '${imageDirectory.path}${Platform.pathSeparator}'
      'class_${DateTime.now().microsecondsSinceEpoch}$extension',
    );

    final File copiedFile = await source.copy(destination.path);
    return copiedFile.path;
  }

  /// Borra únicamente imágenes que estén dentro de class_images.
  /// No elimina rutas externas o antiguas seleccionadas desde la galería.
  Future<void> deleteStoredImage(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) {
      return;
    }

    final Directory documents = await getApplicationDocumentsDirectory();
    final String imageDirectoryPath = Directory(
      '${documents.path}${Platform.pathSeparator}class_images',
    ).absolute.path;

    final File imageFile = File(imagePath).absolute;
    final String allowedPrefix =
        '$imageDirectoryPath${Platform.pathSeparator}';

    if (!imageFile.path.startsWith(allowedPrefix)) {
      return;
    }

    if (await imageFile.exists()) {
      await imageFile.delete();
    }
  }
}
