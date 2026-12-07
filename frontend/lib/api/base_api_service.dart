import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

abstract class BaseApiService {
  static const String defaultBaseUrl = 'http://10.0.2.2:3000';

  String get baseUrl => AuthService().baseUrl;
  String? lastError;

  @protected
  AuthService get auth => AuthService();

  @protected
  Uri buildUri(String path, [Map<String, String>? queryParameters]) {
    final uri = Uri.parse('$baseUrl$path');
    if (queryParameters != null && queryParameters.isNotEmpty) {
      return uri.replace(queryParameters: queryParameters);
    }
    return uri;
  }

  /// Ejecuta una petición HTTP centralizando cookie, cabeceras, try/catch y lastError.
  @protected
  Future<http.Response?> sendRequest(
      String method,
      String path, {
        Map<String, String>? queryParameters,
        Object? body,
        bool requireAuth = true,
        String fallbackError = 'Error en la petición al servidor',
        String Function(String rawError)? errorMapper,
      }) async {
    lastError = null;

    final String? cookie = auth.cookie;
    if (requireAuth && cookie == null) {
      lastError = 'No hay sesión activa.';
      debugPrint('[$runtimeType] Error: No hay sesión activa en AuthService');
      return null;
    }

    final headers = <String, String>{};
    if (cookie != null) {
      headers['Cookie'] = cookie;
    }
    if (body != null || method == 'GET') {
      headers['Content-Type'] = 'application/json';
    }

    final uri = buildUri(path, queryParameters);
    final String? encodedBody = body != null ? jsonEncode(body) : null;

    try {
      late final http.Response response;
      switch (method.toUpperCase()) {
        case 'GET':
          response = await http.get(uri, headers: headers);
          break;
        case 'POST':
          response = await http.post(uri, headers: headers, body: encodedBody);
          break;
        case 'PUT':
          response = await http.put(uri, headers: headers, body: encodedBody);
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers, body: encodedBody);
          break;
        default:
          throw UnsupportedError('Método HTTP no soportado: $method');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }

      lastError = _extractErrorMessage(
        response,
        fallbackError: fallbackError,
        errorMapper: errorMapper,
      );
      debugPrint(
        '[$runtimeType] Error $method $path: ${response.statusCode} - ${response.body}',
      );
      return null;
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      debugPrint('[$runtimeType] Excepción en $method $path: $e');
      return null;
    }
  }

  String _extractErrorMessage(
      http.Response response, {
        required String fallbackError,
        String Function(String rawError)? errorMapper,
      }) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final String rawErr =
        (decoded['error'] ?? decoded['message'] ?? '').toString();
        if (rawErr.isNotEmpty) {
          return errorMapper != null ? errorMapper(rawErr) : rawErr;
        }
      }
    } catch (_) {}
    return '$fallbackError (${response.statusCode})';
  }

  @protected
  dynamic decodeJson(http.Response? response) {
    if (response == null || response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } catch (_) {
      return null;
    }
  }

  @protected
  List parseMapList(dynamic rawList) {
    if (rawList is! List) return [];
    return rawList
        .whereType()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  @protected
  int? parseIntId(dynamic rawId) {
    if (rawId == null) return null;
    if (rawId is int) return rawId;
    if (rawId is num) return rawId.toInt();
    return int.tryParse(rawId.toString());
  }

  @protected
  String formatDateSql(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @protected
  String formatTimeSql(DateTime date) {
    final local = date.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}:'
        '${local.second.toString().padLeft(2, '0')}';
  }
}