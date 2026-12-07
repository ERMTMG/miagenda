import 'package:flutter/foundation.dart';
import 'base_api_service.dart';

abstract class BaseTaskService extends BaseApiService {
  @protected
  Future<List> fetchTasksList(
      String path, {
        DateTime? until,
        String listKey = 'tasks',
        String fallbackError = 'Error al obtener tareas',
      }) async {
    final Map<String, String>? queryParams = until != null
        ? {'until': until.toUtc().toIso8601String()}
        : null;

    final response = await sendRequest(
      'GET',
      path,
      queryParameters: queryParams,
      fallbackError: fallbackError,
    );

    final decoded = decodeJson(response);
    if (decoded is Map && decoded[listKey] is List) {
      return parseMapList(decoded[listKey]);
    }
    if (decoded is List) {
      return parseMapList(decoded);
    }
    return [];
  }

  @protected
  Future? fetchDetailsMap(
      String path, {
        String fallbackError = 'Error al obtener detalles',
      }) async {
    final response = await sendRequest(
      'GET',
      path,
      fallbackError: fallbackError,
    );
    final decoded = decodeJson(response);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  }

  @protected
  int? extractIdFromResponse(
      dynamic decoded, {
        List<String> candidateKeys = const ['taskId', 'virtualTaskId', 'id'],
      }) {
    if (decoded is! Map) return null;
    for (final key in candidateKeys) {
      final parsed = parseIntId(decoded[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }
}