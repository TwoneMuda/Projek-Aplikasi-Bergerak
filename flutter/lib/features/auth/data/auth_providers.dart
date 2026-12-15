import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/data/auth_storage.dart';
import 'package:laporin/features/auth/data/mock_auth_repository.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

final authStorageProvider = Provider<AuthStorage>((ref) {
  return PrefsAuthStorage();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository(storage: ref.watch(authStorageProvider));
});

class AuthController extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() {
    return ref.watch(authRepositoryProvider).restoreSession();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final user = await ref.read(authRepositoryProvider).login(
          email: email,
          password: password,
        );
    state = AsyncData(user);
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final user = await ref.read(authRepositoryProvider).register(
          name: name,
          email: email,
          phone: phone,
          password: password,
        );
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthUser?>(AuthController.new);

final currentUserProvider = Provider<AuthUser?>((ref) {
  return ref.watch(authControllerProvider).value;
});
