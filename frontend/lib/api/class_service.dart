import 'paginated_admin_service.dart';

class ClassService extends PaginatedAdminService {
  int get totalClasses => totalItems;
  set totalClasses(int value) => totalItems = value;

  Future<List<dynamic>> getClasses(
      int numPage, {
        int pageSize = 8,
        String filter = 'none',
        String? filterTerm,
        String order = 'default',
      }) {
    return fetchPaginatedAdminList(
      '/api/admin/classes',
      numPage: numPage,
      listKey: 'classes',
      totalCountKey: 'totalClasses',
      pageSize: pageSize,
      filter: filter,
      filterTerm: filterTerm,
      order: order,
      fallbackError: 'Error al obtener clases',
    );
  }

  Future<int?> createClass(Map<String, dynamic> data) async {
    final response = await sendRequest(
      'POST',
      '/api/admin/classes',
      body: data,
      fallbackError: 'Error al crear clase',
    );
    final decoded = decodeJson(response);
    if (decoded is Map) {
      return parseIntId(decoded['classId'] ?? decoded['id']);
    }
    return null;
  }

  Future<bool> addClassMember(int classId, int userId) async {
    final response = await sendRequest(
      'POST',
      '/api/admin/classes/$classId/members',
      body: {'userId': userId},
      fallbackError: 'Error al añadir miembro a la clase',
    );
    return response != null;
  }

  Future<bool> updateClass(int classId, Map<String, dynamic> data) async {
    final response = await sendRequest(
      'PUT',
      '/api/admin/classes/$classId',
      body: data,
      fallbackError: 'Error al actualizar clase',
    );
    return response != null;
  }

  Future<List<int>> getClassMembers(int classId) async {
    final response = await sendRequest(
      'GET',
      '/api/admin/classes/$classId/members',
      fallbackError: 'Error al obtener miembros',
    );
    final data = decodeJson(response);
    return data is Map ? List<int>.from(data['userIds'] ?? []) : [];
  }

  Future<bool> deleteClassMember(int classId, int memberId) async {
    final response = await sendRequest(
      'DELETE',
      '/api/admin/classes/$classId/members/$memberId',
      fallbackError: 'Error al eliminar miembro',
    );
    return response != null;
  }

  Future<bool> deleteClass(int classId) async {
    final response = await sendRequest(
      'DELETE',
      '/api/admin/classes/$classId',
      fallbackError: 'Error al eliminar clase',
    );
    return response != null;
  }
}