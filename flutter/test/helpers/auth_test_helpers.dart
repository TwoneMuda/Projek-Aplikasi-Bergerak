import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

class MemoryStorage implements KeyValueStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

class SignedInAuthRepository implements AuthRepository {
  const SignedInAuthRepository();

  static const user = AuthUser(
    id: 1,
    name: 'Budi Santoso',
    email: 'budi@example.com',
    phone: '081234567801',
  );

  @override
  Future<AuthUser?> restoreSession() async => user;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    return user;
  }

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    return user;
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthUser> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    return AuthUser(id: user.id, name: name, email: email, phone: phone);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}
