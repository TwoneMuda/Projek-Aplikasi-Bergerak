import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:laporin/core/api/api_exception.dart';

class ApiClient {
  ApiClient({
    required String baseUrl,
    http.Client? httpClient,
    this.tokenProvider,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 20),
  }) : baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _http = httpClient ?? http.Client();

  static const _connectionError =
      'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';

  final String baseUrl;
  final Future<String?> Function()? tokenProvider;
  final void Function()? onUnauthorized;
  final Duration timeout;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) {
    return _send('GET', path, query: query);
  }

  Future<Map<String, dynamic>> post(String path, {Object? body}) {
    return _send('POST', path, body: body);
  }

  Future<Map<String, dynamic>> put(String path, {Object? body}) {
    return _send('PUT', path, body: body);
  }

  Future<Map<String, dynamic>> patch(String path, {Object? body}) {
    return _send('PATCH', path, body: body);
  }

  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>> multipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    List<http.MultipartFile> files = const [],
  }) async {
    try {
      final request = http.MultipartRequest(method, _uri(path))
        ..headers.addAll(await _headers(json: false))
        ..fields.addAll(fields)
        ..files.addAll(files);
      final streamed = await _http.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      _notifyIfUnauthorized(response, request.headers);
      return _decode(response);
    } on TimeoutException {
      throw const ApiException(_connectionError);
    } on http.ClientException {
      throw const ApiException(_connectionError);
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    try {
      final request = http.Request(method, _uri(path, query));
      request.headers.addAll(await _headers(json: body != null));
      if (body != null) {
        request.body = jsonEncode(body);
      }
      final streamed = await _http.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      _notifyIfUnauthorized(response, request.headers);
      return _decode(response);
    } on TimeoutException {
      throw const ApiException(_connectionError);
    } on http.ClientException {
      throw const ApiException(_connectionError);
    }
  }

  void _notifyIfUnauthorized(
    http.Response response,
    Map<String, String> requestHeaders,
  ) {
    if (response.statusCode == 401 &&
        requestHeaders.containsKey('Authorization')) {
      onUnauthorized?.call();
    }
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalized');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: {...uri.queryParameters, ...query});
  }

  Future<Map<String, String>> _headers({required bool json}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (json) {
      headers['Content-Type'] = 'application/json';
    }
    final token = await tokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic>? payload;
    if (response.bodyBytes.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        }
      } on FormatException {
        payload = null;
      }
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      if (payload == null) {
        throw const ApiException('Terjadi kesalahan pada server');
      }
      return payload;
    }

    final message = payload?['message'];
    final rawData = payload?['data'];
    final errors = rawData is Map<String, dynamic>
        ? rawData
        : const <String, dynamic>{};
    final fallback = switch (status) {
      401 => 'Sesi berakhir, silakan masuk lagi',
      403 => 'Anda tidak memiliki akses untuk aksi ini',
      404 => 'Data tidak ditemukan',
      413 => 'Ukuran file terlalu besar',
      429 => 'Terlalu banyak permintaan, coba lagi beberapa saat lagi',
      >= 500 => 'Terjadi kesalahan pada server',
      _ => 'Permintaan gagal diproses',
    };

    throw ApiException(
      message is String && message.isNotEmpty ? message : fallback,
      statusCode: status,
      errors: errors,
    );
  }
}
