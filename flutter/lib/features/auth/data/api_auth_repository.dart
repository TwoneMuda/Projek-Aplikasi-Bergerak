import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/core/api/api_exception.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/data/auth_session.dart';
import 'package:laporin/features/auth/domain/auth_exception.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({required this.client, required this.storage});

  final ApiClient client;
  final KeyValueStorage storage;

  @override
  Future<AuthUser?> restoreSession() async {
    final raw = await storage.read(authSessionKey);
    final session = await readAuthSession(storage);
    if (session == null || session.token.startsWith('mock-')) {
      if (raw != null) {
        await storage.delete(authSessionKey);
      }
      return null;
    }
    return session.user;
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await client.post(
        '/login',
        body: {'email': email.trim(), 'password': password},
      );
      return await _saveAuthResponse(response);
    } on AuthException {
      rethrow;
    } on ApiException catch (error) {
      if (error.statusCode == 422) {
        throw _mapAuthError(error);
      }
      throw AuthException(error.message);
    } catch (_) {
      throw const AuthException('Terjadi kesalahan. Coba lagi.');
    }
  }

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final response = await client.post(
        '/register',
        body: {
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'password': password,
          'password_confirmation': password,
        },
      );
      return await _saveAuthResponse(response);
    } on AuthException {
      rethrow;
    } on ApiException catch (error) {
      throw _mapAuthError(error);
    } catch (_) {
      throw const AuthException('Terjadi kesalahan. Coba lagi.');
    }
  }

  @override
  Future<void> logout() async {
    try {
      await client.post('/logout');
    } on ApiException {
      // Sesi lokal tetap dihapus meskipun token sudah tidak berlaku.
    } catch (_) {
    } finally {
      await storage.delete(authSessionKey);
    }
  }

  @override
  Future<void> clearSession() => storage.delete(authSessionKey);

  @override
  Future<AuthUser> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final session = await readAuthSession(storage);
    if (session == null) {
      throw const AuthException('Sesi berakhir, silakan masuk lagi');
    }

    try {
      final response = await client.put(
        '/profile',
        body: {
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
        },
      );
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const AuthException('Gagal menyimpan perubahan. Coba lagi.');
      }
      final updated = AuthUser.fromJson(data);
      await writeAuthSession(storage, token: session.token, user: updated);
      return updated;
    } on AuthException {
      rethrow;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        throw const AuthException('Sesi berakhir, silakan masuk lagi');
      }
      throw _mapAuthError(error);
    } catch (_) {
      throw const AuthException('Gagal menyimpan perubahan. Coba lagi.');
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await client.put(
        '/profile/password',
        body: {
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': newPassword,
        },
      );
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        throw const AuthException('Sesi berakhir, silakan masuk lagi');
      }
      final fieldErrors = _passwordFieldErrors(error);
      if (fieldErrors.isNotEmpty) {
        final first = fieldErrors.entries.first;
        throw AuthException(
          first.value,
          field: first.key,
          fieldErrors: fieldErrors,
        );
      }
      throw AuthException(error.message);
    } catch (_) {
      throw const AuthException('Gagal mengganti password. Coba lagi.');
    }
  }

  Future<AuthUser> _saveAuthResponse(Map<String, dynamic> response) async {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AuthException('Terjadi kesalahan. Coba lagi.');
    }
    final token = data['token'];
    final rawUser = data['user'];
    if (token is! String || token.isEmpty || rawUser is! Map<String, dynamic>) {
      throw const AuthException('Terjadi kesalahan. Coba lagi.');
    }
    final user = AuthUser.fromJson(rawUser);
    await writeAuthSession(storage, token: token, user: user);
    return user;
  }

  AuthException _mapAuthError(ApiException error) {
    final raw = error.fieldErrors;
    final fields = <String, String>{};
    if (raw.containsKey('name')) {
      fields['name'] = 'Nama tidak valid';
    }
    final emailError = raw['email'];
    if (emailError != null) {
      fields['email'] = emailError.toLowerCase().contains('taken')
          ? 'Email sudah terdaftar'
          : 'Email tidak valid';
    }
    if (raw.containsKey('phone')) {
      fields['phone'] = 'Nomor telepon tidak valid';
    }
    final passwordError = raw['password'];
    if (passwordError != null) {
      final lower = passwordError.toLowerCase();
      if (lower.contains('confirmation') || lower.contains('match')) {
        fields['passwordConfirmation'] = 'Konfirmasi password tidak cocok';
      } else if (lower.contains('at least') || lower.contains('min')) {
        fields['password'] = 'Password minimal 8 karakter';
      } else {
        fields['password'] = 'Password tidak valid';
      }
    }
    if (raw.containsKey('password_confirmation')) {
      fields['passwordConfirmation'] = 'Konfirmasi password tidak cocok';
    }
    if (fields.isNotEmpty) {
      final first = fields.entries.first;
      return AuthException(first.value, field: first.key, fieldErrors: fields);
    }
    if (error.statusCode == 401) {
      return const AuthException('Sesi berakhir, silakan masuk lagi');
    }
    return AuthException(error.message);
  }

  Map<String, String> _passwordFieldErrors(ApiException error) {
    final raw = error.fieldErrors;
    final fields = <String, String>{};
    final currentError = raw['current_password'];
    if (currentError != null) {
      fields['currentPassword'] = currentError;
    }
    final passwordError = raw['password'];
    if (passwordError != null) {
      final lower = passwordError.toLowerCase();
      if (lower.contains('confirmation') || lower.contains('match')) {
        fields['passwordConfirmation'] = 'Konfirmasi password baru tidak cocok';
      } else if (lower.contains('different')) {
        fields['newPassword'] =
            'Password baru tidak boleh sama dengan password saat ini';
      } else if (lower.contains('at least') || lower.contains('min')) {
        fields['newPassword'] = 'Password baru minimal 8 karakter';
      } else {
        fields['newPassword'] = 'Password baru tidak valid';
      }
    }
    if (raw.containsKey('password_confirmation') &&
        !fields.containsKey('passwordConfirmation')) {
      fields['passwordConfirmation'] = 'Konfirmasi password baru tidak cocok';
    }
    return fields;
  }
}
