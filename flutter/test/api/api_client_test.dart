import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/core/api/api_exception.dart';

http.Response _json(Object? body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _errorBody() {
  return {
    'success': false,
    'message': 'Silakan login terlebih dahulu',
    'data': null,
  };
}

void main() {
  test('memanggil onUnauthorized saat request bertoken mendapat 401', () async {
    var unauthorizedCalls = 0;
    final client = ApiClient(
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer token-expired');
        return _json(_errorBody(), status: 401);
      }),
      tokenProvider: () async => 'token-expired',
      onUnauthorized: () => unauthorizedCalls++,
    );

    await expectLater(
      client.get('/claims'),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 401),
      ),
    );
    expect(unauthorizedCalls, 1);
  });

  test(
    'memanggil onUnauthorized saat multipart bertoken mendapat 401',
    () async {
      var unauthorizedCalls = 0;
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        httpClient: MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer token-expired');
          return _json(_errorBody(), status: 401);
        }),
        tokenProvider: () async => 'token-expired',
        onUnauthorized: () => unauthorizedCalls++,
      );

      await expectLater(
        client.multipart('POST', '/items/1/claims'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'status',
            401,
          ),
        ),
      );
      expect(unauthorizedCalls, 1);
    },
  );

  test('tidak memanggil onUnauthorized untuk 401 tanpa token', () async {
    var unauthorizedCalls = 0;
    final client = ApiClient(
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((request) async {
        expect(request.headers['authorization'], isNull);
        return _json(_errorBody(), status: 401);
      }),
      tokenProvider: () async => null,
      onUnauthorized: () => unauthorizedCalls++,
    );

    await expectLater(
      client.post('/login'),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 401),
      ),
    );
    expect(unauthorizedCalls, 0);
  });

  test('tidak memanggil onUnauthorized untuk status selain 401', () async {
    var unauthorizedCalls = 0;
    final client = ApiClient(
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((request) async {
        return _json(_errorBody(), status: 403);
      }),
      tokenProvider: () async => 'token-abc',
      onUnauthorized: () => unauthorizedCalls++,
    );

    await expectLater(
      client.get('/items/1/claims'),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 403),
      ),
    );
    expect(unauthorizedCalls, 0);
  });
}
