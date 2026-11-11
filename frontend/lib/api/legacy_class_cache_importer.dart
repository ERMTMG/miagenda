import 'dart:convert';
import 'dart:io';

import 'class_service.dart';
import 'class_storage_service.dart';

/// Importación de una sola vez de las clases guardadas por la versión local anterior.
/// Después de una importación correcta, la caché antigua se vacía. Las altas,
/// modificaciones, consultas y bajas normales siempre se hacen por HTTP.
class LegacyClassCacheImporter {
  LegacyClassCacheImporter({
    required ClassService api,
    ClassStorageService? storage,
  })  : _api = api,
        _storage = storage ?? ClassStorageService();

  final ClassService _api;
  final ClassStorageService _storage;

  Future<int> importIfPresent(List<Map<String, dynamic>> remoteClasses) async {
    final legacyClasses = await _storage.loadClasses();
    if (legacyClasses.isEmpty) return 0;

    final existingNames = remoteClasses
        .map((item) => (item['className'] ?? item['name'] ?? '').toString())
        .where((name) => name.isNotEmpty)
        .toSet();

    final importedImagePaths = <String>[];
    var importedCount = 0;

    for (final legacy in legacyClasses) {
      final name = (legacy['name'] ?? legacy['className'] ?? '').toString().trim();
      if (name.isEmpty || existingNames.contains(name)) continue;

      final payload = <String, dynamic>{
        'className': name,
        'classroom': (legacy['classroom'] ?? legacy['room'] ?? '').toString(),
        'teacher': (legacy['teacher'] ?? legacy['teacher_name'] ?? '').toString(),
        'pictogramId': 'class',
        'schedules': _convertSchedules(legacy['schedules']),
      };

      final imagePath = legacy['imagePath']?.toString();
      if (imagePath != null && imagePath.isNotEmpty) {
        final imageFile = File(imagePath);
        if (await imageFile.exists()) {
          final bytes = await imageFile.readAsBytes();
          if (bytes.length > 8 * 1024 * 1024) {
            // No se borra la caché si hay un archivo que todavía no podemos migrar.
            throw Exception('La imagen de "$name" supera los 8 MB. Redúcela antes de importar las clases antiguas.');
          }
          payload['imageBlob'] = base64Encode(bytes);
          importedImagePaths.add(imagePath);
        }
      }

      await _api.createClass(payload);
      existingNames.add(name);
      importedCount++;
    }

    // Solo se limpia la copia local cuando todos los envíos HTTP han terminado bien.
    await _storage.saveClasses(<Map<String, dynamic>>[]);
    for (final imagePath in importedImagePaths) {
      await _storage.deleteStoredImage(imagePath);
    }
    return importedCount;
  }

  List<Map<String, dynamic>> _convertSchedules(dynamic rawSchedules) {
    if (rawSchedules is! List) return <Map<String, dynamic>>[];
    final result = <Map<String, dynamic>>[];

    for (final raw in rawSchedules) {
      if (raw is Map) {
        final day = _validDay(raw['day']?.toString());
        result.add({
          'day': day,
          'startTime': _toApiTime(raw['startTime']?.toString()),
          'endTime': _toApiTime(raw['endTime']?.toString()),
        });
        continue;
      }

      if (raw is String) {
        final match = RegExp(r'^([^:]+):\s*(.*?)\s*-\s*(.*?)\s*$').firstMatch(raw.trim());
        if (match != null) {
          result.add({
            'day': _validDay(match.group(1)),
            'startTime': _toApiTime(match.group(2)),
            'endTime': _toApiTime(match.group(3)),
          });
        }
      }
    }

    return result;
  }

  String _validDay(String? value) {
    const days = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
    return days.contains(value) ? value! : 'Lunes';
  }

  String? _toApiTime(String? value) {
    if (value == null || value.trim().isEmpty || value == 'Sin inicio' || value == 'Sin fin') {
      return null;
    }
    final match = RegExp(r'^(\d{1,2}):(\d{2})(?:\s*([ap])\.?m\.?)?$', caseSensitive: false)
        .firstMatch(value.trim());
    if (match == null) return null;

    var hour = int.tryParse(match.group(1) ?? '') ?? -1;
    final minute = int.tryParse(match.group(2) ?? '') ?? -1;
    final period = match.group(3)?.toLowerCase();
    if (minute < 0 || minute > 59) return null;
    if (period != null) {
      if (hour < 1 || hour > 12) return null;
      hour %= 12;
      if (period == 'p') hour += 12;
    }
    if (hour < 0 || hour > 23) return null;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
}
