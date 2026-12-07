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
}