import 'package:flutter/foundation.dart';
import 'base_api_service.dart';

abstract class PaginatedAdminService extends BaseApiService {
  int totalPages = 1;

  @protected
  int totalItems = 0;

  @protected
  Future<List<dynamic>> fetchPaginatedAdminList(
      String path, {
        required int numPage,
        required String listKey,
        required String totalCountKey,
        int pageSize = 8,
        String filter = 'none',
        String? filterTerm,
        String order = 'default',
        String fallbackError = 'Error al obtener listado paginado',
      }) async {
    final Map<String, String> queryParams = {
      'page': numPage.toString(),
      'pageSize': pageSize.toString(),
      'filter': filter,
      'order': order,
    };

    if (filterTerm != null && filterTerm.trim().isNotEmpty) {
      queryParams['filterTerm'] = filterTerm.trim();
    }

    final response = await sendRequest(
      'GET',
      path,
      queryParameters: queryParams,
      fallbackError: fallbackError,
    );

    final data = decodeJson(response);
    if (data is Map) {
      totalPages = data['totalPages'] ?? 1;
      totalItems = data[totalCountKey] ?? 0;
      return data[listKey] ?? [];
    }
    return [];
  }
}