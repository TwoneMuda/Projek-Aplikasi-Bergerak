import 'package:laporin/features/auth/domain/auth_user.dart';

abstract interface class AuthRepository {
  Future<AuthUser?> restoreSession();

  Future<AuthUser> login({required String email, required String password});

  Future<AuthUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  Future<void> logout();

  Future<void> clearSession();

  Future<AuthUser> updateProfile({
    required String name,
    required String email,
    required String phone,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
