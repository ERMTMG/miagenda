import 'paginated_admin_service.dart';

class AdminService extends PaginatedAdminService {
  Map<String, dynamic> actualUser = {};

  int get totalUsers => totalItems;
  set totalUsers(int value) => totalItems = value;

  Future<List<dynamic>> getUsers() async {
    final response = await sendRequest(
      'GET',
      '/api/admin/users/lite',
      fallbackError: 'Error al obtener usuarios',
    );
    final data = decodeJson(response);
    return data is Map ? (data['users'] ?? []) : [];
  }

  Future<List<dynamic>> getPaginatedUsers(
      int numPage, {
        int pageSize = 8,
        String filter = 'none',
        String? filterTerm,
        String order = 'default',
      }) {
    return fetchPaginatedAdminList(
      '/api/admin/users',
      numPage: numPage,
      listKey: 'users',
      totalCountKey: 'totalUsers',
      pageSize: pageSize,
      filter: filter,
      filterTerm: filterTerm,
      order: order,
      fallbackError: 'Error al obtener usuarios',
    );
  }

  Future<bool> createUser(Map<String, dynamic> userData) async {
    final response = await sendRequest(
      'POST',
      '/api/admin/users',
      body: userData,
      fallbackError: 'Error al crear usuario',
    );
    return response != null;
  }

  Future<bool> switchUserState(int userId) async {
    final response = await sendRequest(
      'DELETE',
      '/api/admin/users/$userId',
      fallbackError: 'Error al alternar estado del usuario',
    );
    return response != null;
  }

  Future<bool> loadUserById(int userId) async {
    final response = await sendRequest(
      'GET',
      '/api/admin/users/$userId',
      fallbackError: 'Error al obtener usuario',
    );
    final data = decodeJson(response);
    if (data is Map) {
      actualUser = Map<String, dynamic>.from(data);
      return true;
    }
    return false;
  }

  Future<bool> modifyUser(
      int userId,
      Map<String, dynamic> nuevosDatos,
      Map<String, dynamic> datosAntiguos,
      ) async {
    final String? role = nuevosDatos['userRole']?.toString();

    final Map<String, dynamic> putBody = {
      'username': nuevosDatos['username'],
      if (nuevosDatos.containsKey('userImgBlob'))
        'userImgBlob': nuevosDatos['userImgBlob'],
      if (role == 'student' && nuevosDatos['autonomyPermission'] is bool)
        'autonomyPermission': nuevosDatos['autonomyPermission'],
    };

    final putResponse = await sendRequest(
      'PUT',
      '/api/admin/users/$userId',
      body: putBody,
      fallbackError: 'Error al modificar usuario',
    );
    if (putResponse == null) return false;

    if (role == 'student') {
      await _syncListDiff<String>(
        oldItems: List<String>.from(datosAntiguos['dietaryRestrictions'] ?? []),
        newItems: List<String>.from(nuevosDatos['dietaryRestrictions'] ?? []),
        endpoint: '/api/admin/users/$userId/dietRestrictions',
        buildPostBody: (item) => {'restriction': item},
      );
    } else if (role == 'family-tutor' || role == 'professional') {
      await _syncListDiff<int>(
        oldItems: List<int>.from(datosAntiguos['monitoredStudentIds'] ?? []),
        newItems: List<int>.from(nuevosDatos['monitoredStudentIds'] ?? []),
        endpoint: '/api/admin/users/$userId/managedStudents',
        buildPostBody: (item) => {'managedStudentId': item},
      );
    }

    return true;
  }

  Future<void> _syncListDiff<T>({
    required List<T> oldItems,
    required List<T> newItems,
    required String endpoint,
    required Map<String, dynamic> Function(T item) buildPostBody,
  }) async {
    final toAdd = newItems.where((x) => !oldItems.contains(x));
    final toRemove = oldItems.where((x) => !newItems.contains(x));

    for (final item in toAdd) {
      await sendRequest('POST', endpoint, body: buildPostBody(item));
    }
    for (final item in toRemove) {
      await sendRequest('DELETE', '$endpoint/$item');
    }
  }

  Future<bool> resetUserPassword(int userId) async {
    final response = await sendRequest(
      'POST',
      '/api/admin/users/$userId/password/reset',
      fallbackError: 'Error al restablecer la contraseña',
      errorMapper: (rawErr) {
        if (rawErr == 'Invalid user ID') {
          return 'No se puede restablecer la contraseña de este usuario.';
        }
        return rawErr;
      },
    );

    final data = decodeJson(response);
    if (data is Map && data['success'] == true) {
      return true;
    }
    if (response != null) {
      lastError = 'No se pudo confirmar el restablecimiento de contraseña.';
    }
    return false;
  }
}