import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/data/auth_storage.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

class MemoryAuthStorage implements AuthStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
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
}
