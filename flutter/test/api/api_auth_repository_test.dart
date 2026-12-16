import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/features/auth/data/api_auth_repository.dart';
import 'package:laporin/features/auth/data/auth_session.dart';
import 'package:laporin/features/auth/domain/auth_exception.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

import '../helpers/auth_test_helpers.dart';

http.Response _json(Object? body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _userJson({
  int id = 1,
  String name = 'Budi Santoso',
  String email = 'budi@example.com',
  String phone = '081234567801',
}) {
  return {'id': id, 'name': name, 'email': email, 'phone': phone};
}

void main() {
  late MemoryStorage storage;

  setUp(() {
    storage = MemoryStorage();
  });

  ApiAuthRepository createRepository(MockClientHandler handler) {
    final client = ApiClient(
      baseUrl: 'http://api.test/api',
      httpClient: MockClient(handler),
      tokenProvider: () => readAuthToken(storage),
    );
    return ApiAuthRepository(client: client, storage: storage);
  }

  Future<void> writeSession(String token) {
    return writeAuthSession(storage, token: token, user: AuthUserFactory.budi);
  }

  test('login menyimpan sesi dan mengirim kredensial yang benar', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(), 'http://api.test/api/login');
      expect(request.headers['content-type'], contains('application/json'));
      expect(jsonDecode(request.body), {
        'email': 'budi@example.com',
        'password': 'password',
      });
      return _json({
        'success': true,
        'message': 'Login berhasil',
        'data': {'user': _userJson(), 'token': 'token-123'},
      });
    });

    final user = await repository.login(
      email: 'budi@example.com',
      password: 'password',
    );

    expect(user.id, 1);
    expect(user.name, 'Budi Santoso');
    final session = await readAuthSession(storage);
    expect(session, isNotNull);
    expect(session!.token, 'token-123');
    expect(session.user.email, 'budi@example.com');
  });

  test('login dengan kredensial salah melempar AuthException', () async {
    final repository = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Email atau password salah',
        'data': null,
      }, status: 401);
    });

    await expectLater(
      repository.login(email: 'budi@example.com', password: 'salah'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Email atau password salah',
        ),
      ),
    );
    expect(await readAuthSession(storage), isNull);
  });

  test('register mengirim konfirmasi password dan menyimpan sesi', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/register');
      expect(jsonDecode(request.body), {
        'name': 'Rina Anggraini',
        'email': 'rina@example.com',
        'phone': '081299998888',
        'password': 'rahasia123',
        'password_confirmation': 'rahasia123',
      });
      return _json({
        'success': true,
        'message': 'Registrasi berhasil',
        'data': {
          'user': _userJson(
            id: 5,
            name: 'Rina Anggraini',
            email: 'rina@example.com',
            phone: '081299998888',
          ),
          'token': 'token-baru',
        },
      }, status: 201);
    });

    final user = await repository.register(
      name: 'Rina Anggraini',
      email: 'rina@example.com',
      phone: '081299998888',
      password: 'rahasia123',
    );

    expect(user.id, 5);
    expect((await readAuthSession(storage))!.token, 'token-baru');
  });

  test('register dengan email terdaftar menandai field email', () async {
    final repository = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Data yang dikirim tidak valid',
        'data': {
          'email': ['The email has already been taken.'],
        },
      }, status: 422);
    });

    await expectLater(
      repository.register(
        name: 'Budi Lain',
        email: 'budi@example.com',
        phone: '081234567801',
        password: 'rahasia123',
      ),
      throwsA(
        isA<AuthException>()
            .having(
              (error) => error.message,
              'message',
              'Email sudah terdaftar',
            )
            .having((error) => error.field, 'field', 'email'),
      ),
    );
    expect(await readAuthSession(storage), isNull);
  });

  test(
    'register memetakan semua error validasi ke field masing-masing',
    () async {
      final repository = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'name': ['The name field is required.'],
            'email': ['The email field must be a valid email address.'],
            'phone': [
              'The phone field must not be greater than 20 characters.',
            ],
            'password': ['The password field confirmation does not match.'],
          },
        }, status: 422);
      });

      await expectLater(
        repository.register(
          name: 'Budi Lain',
          email: 'budi@example.com',
          phone: '081234567801',
          password: 'rahasia123',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.allFieldErrors,
            'fieldErrors',
            {
              'name': 'Nama tidak valid',
              'email': 'Email tidak valid',
              'phone': 'Nomor telepon tidak valid',
              'passwordConfirmation': 'Konfirmasi password tidak cocok',
            },
          ),
        ),
      );

      final shortPassword = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'password': ['The password field must be at least 8 characters.'],
          },
        }, status: 422);
      });

      await expectLater(
        shortPassword.register(
          name: 'Budi Lain',
          email: 'budi.lain@example.com',
          phone: '081234567801',
          password: 'rahasia1',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.allFieldErrors,
            'fieldErrors',
            {'password': 'Password minimal 8 karakter'},
          ),
        ),
      );
    },
  );

  test(
    'restoreSession membaca sesi tersimpan dan membersihkan sesi rusak',
    () async {
      final repository = createRepository((request) async => _json({}));

      expect(await repository.restoreSession(), isNull);

      await storage.write(authSessionKey, '{bukan json');
      expect(await repository.restoreSession(), isNull);
      expect(await storage.read(authSessionKey), isNull);

      await writeSession('mock-1-1700000000');
      expect(await repository.restoreSession(), isNull);
      expect(await storage.read(authSessionKey), isNull);

      await writeSession('token-abc');
      final user = await repository.restoreSession();
      expect(user, isNotNull);
      expect(user!.email, 'budi@example.com');
    },
  );

  test('logout memanggil endpoint dengan token lalu menghapus sesi', () async {
    await writeSession('token-abc');
    var called = false;
    final repository = createRepository((request) async {
      called = true;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/logout');
      expect(request.headers['authorization'], 'Bearer token-abc');
      return _json({
        'success': true,
        'message': 'Logout berhasil',
        'data': null,
      });
    });

    await repository.logout();

    expect(called, isTrue);
    expect(await storage.read(authSessionKey), isNull);
  });

  test(
    'logout tetap menghapus sesi saat server tidak bisa dihubungi',
    () async {
      await writeSession('token-abc');
      final repository = createRepository((request) async {
        throw http.ClientException('gagal');
      });

      await repository.logout();

      expect(await storage.read(authSessionKey), isNull);
    },
  );

  test('updateProfile memperbarui pengguna tanpa mengganti token', () async {
    await writeSession('token-abc');
    final repository = createRepository((request) async {
      expect(request.method, 'PUT');
      expect(request.url.path, '/api/profile');
      expect(request.headers['authorization'], 'Bearer token-abc');
      expect(jsonDecode(request.body), {
        'name': 'Budi Baru',
        'email': 'budi.baru@example.com',
        'phone': '081200001111',
      });
      return _json({
        'success': true,
        'message': 'Profil berhasil diperbarui',
        'data': _userJson(
          name: 'Budi Baru',
          email: 'budi.baru@example.com',
          phone: '081200001111',
        ),
      });
    });

    final user = await repository.updateProfile(
      name: 'Budi Baru',
      email: 'budi.baru@example.com',
      phone: '081200001111',
    );

    expect(user.name, 'Budi Baru');
    final session = await readAuthSession(storage);
    expect(session!.token, 'token-abc');
    expect(session.user.email, 'budi.baru@example.com');
  });

  test('updateProfile dengan email terpakai menandai field email', () async {
    await writeSession('token-abc');
    final repository = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Data yang dikirim tidak valid',
        'data': {
          'email': ['The email has already been taken.'],
        },
      }, status: 422);
    });

    await expectLater(
      repository.updateProfile(
        name: 'Budi',
        email: 'siti@example.com',
        phone: '0812',
      ),
      throwsA(
        isA<AuthException>()
            .having((error) => error.field, 'field', 'email')
            .having(
              (error) => error.message,
              'message',
              'Email sudah terdaftar',
            ),
      ),
    );
    expect((await readAuthSession(storage))!.user.email, 'budi@example.com');
  });

  test(
    'updateProfile memetakan semua error validasi ke field masing-masing',
    () async {
      await writeSession('token-abc');
      final repository = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'name': ['The name field is required.'],
            'email': ['The email has already been taken.'],
            'phone': [
              'The phone field must not be greater than 20 characters.',
            ],
          },
        }, status: 422);
      });

      await expectLater(
        repository.updateProfile(
          name: 'Budi',
          email: 'siti@example.com',
          phone: '0812',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.allFieldErrors,
            'fieldErrors',
            {
              'name': 'Nama tidak valid',
              'email': 'Email sudah terdaftar',
              'phone': 'Nomor telepon tidak valid',
            },
          ),
        ),
      );
      expect((await readAuthSession(storage))!.user.email, 'budi@example.com');
    },
  );

  test('changePassword mengirim data yang benar', () async {
    await writeSession('token-abc');
    final repository = createRepository((request) async {
      expect(request.method, 'PUT');
      expect(request.url.path, '/api/profile/password');
      expect(request.headers['authorization'], 'Bearer token-abc');
      expect(jsonDecode(request.body), {
        'current_password': 'password',
        'password': 'passwordBaru123',
        'password_confirmation': 'passwordBaru123',
      });
      return _json({
        'success': true,
        'message': 'Password berhasil diganti',
        'data': null,
      });
    });

    await repository.changePassword(
      currentPassword: 'password',
      newPassword: 'passwordBaru123',
    );
  });

  test(
    'changePassword memetakan error password saat ini dan password baru',
    () async {
      await writeSession('token-abc');
      final wrongCurrent = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Password saat ini salah',
          'data': {
            'current_password': ['Password saat ini salah'],
          },
        }, status: 422);
      });

      await expectLater(
        wrongCurrent.changePassword(
          currentPassword: 'salah',
          newPassword: 'passwordBaru123',
        ),
        throwsA(
          isA<AuthException>()
              .having((error) => error.field, 'field', 'currentPassword')
              .having(
                (error) => error.message,
                'message',
                'Password saat ini salah',
              ),
        ),
      );

      final samePassword = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'password': [
              'The password field must be different from current password.',
            ],
          },
        }, status: 422);
      });

      await expectLater(
        samePassword.changePassword(
          currentPassword: 'password',
          newPassword: 'password',
        ),
        throwsA(
          isA<AuthException>()
              .having((error) => error.field, 'field', 'newPassword')
              .having(
                (error) => error.message,
                'message',
                'Password baru tidak boleh sama dengan password saat ini',
              ),
        ),
      );

      final mismatchConfirmation = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'password': ['The password field confirmation does not match.'],
          },
        }, status: 422);
      });

      await expectLater(
        mismatchConfirmation.changePassword(
          currentPassword: 'password',
          newPassword: 'passwordBaru123',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.allFieldErrors,
            'fieldErrors',
            {'passwordConfirmation': 'Konfirmasi password baru tidak cocok'},
          ),
        ),
      );
    },
  );

  test('kegagalan koneksi diteruskan sebagai pesan yang jelas', () async {
    final repository = createRepository((request) async {
      throw http.ClientException('gagal');
    });

    await expectLater(
      repository.login(email: 'budi@example.com', password: 'password'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
        ),
      ),
    );
  });
}

class AuthUserFactory {
  static const budi = AuthUser(
    id: 1,
    name: 'Budi Santoso',
    email: 'budi@example.com',
    phone: '081234567801',
  );
}
