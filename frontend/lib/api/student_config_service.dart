import 'base_api_service.dart';

class StudentConfigService extends BaseApiService {
  Map<String, dynamic> configActual = {};

  Future<bool> getConfig() async {
    final response = await sendRequest(
      'GET',
      '/api/student/config',
      fallbackError: 'Error al cargar la configuración',
    );
    final decoded = decodeJson(response);
    if (decoded is Map) {
      configActual = Map<String, dynamic>.from(decoded);
      return true;
    }
    if (response != null) {
      lastError = 'Formato de configuración no válido.';
    }
    return false;
  }

  Future<bool> updateConfig(Map<String, dynamic> changes) async {
    final response = await sendRequest(
      'PUT',
      '/api/student/config',
      body: changes,
      fallbackError: 'Error al guardar la configuración',
      errorMapper: (rawErr) => rawErr == 'No autonomy permission'
          ? 'No tienes permiso para cambiar tu configuración. Pide ayuda a tu tutor.'
          : rawErr,
    );

    if (response != null) {
      configActual.addAll(changes);
      return true;
    }
    return false;
  }

  /// Obtiene la configuración de un alumno gestionado por un profesional.
  Future? getManagedStudentConfig(int studentId) async {
    final response = await sendRequest(
      'GET',
      '/api/professional/managedStudents/$studentId/config',
      fallbackError: 'Error al cargar la configuración del alumno',
      errorMapper: (rawErr) => rawErr == 'Student not managed'
          ? 'Este alumno no está asignado a tu perfil.'
          : rawErr,
    );
    final decoded = decodeJson(response);
    if (decoded is Map) {
      configActual = Map<String, dynamic>.from(decoded);
      return configActual;
    }
    if (response != null) {
      lastError = 'Formato de configuración no válido.';
    }
    return null;
  }

  /// Modifica la configuración de un alumno sin autonomía (solo profesionales).
  Future<bool> updateManagedStudentConfig(
      int studentId,
      Map<String, dynamic> changes,
      ) async {
    final response = await sendRequest(
      'PUT',
      '/api/professional/managedStudents/$studentId/config',
      body: changes,
      fallbackError: 'Error al guardar la configuración del alumno',
      errorMapper: (rawErr) {
        if (rawErr == 'Student is autonomous') {
          return 'Este alumno tiene permisos de autonomía y gestiona su propia personalización.';
        }
        if (rawErr == 'Student not managed') {
          return 'No tienes permiso para modificar la configuración de este alumno.';
        }
        return rawErr;
      },
    );

    if (response != null) {
      configActual.addAll(changes);
      return true;
    }
    return false;
  }
}