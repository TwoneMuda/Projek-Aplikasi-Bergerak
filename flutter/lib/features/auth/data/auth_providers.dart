import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/core/api/api_providers.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/api_auth_repository.dart';
import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(
    client: ref.watch(apiClientProvider),
    storage: ref.watch(storageProvider),
  );
});

class SessionExpiredController extends Notifier<bool> {
  @override
  bool build() => false;

  void markExpired() => state = true;

  void clear() => state = false;
}

final sessionExpiredProvider = NotifierProvider<SessionExpiredController, bool>(
  SessionExpiredController.new,
);

class AuthController extends AsyncNotifier<AuthUser?> {
  bool _expiring = false;
  bool _loggingOut = false;

  @override
  Future<AuthUser?> build() {
    ref.listen(unauthorizedProvider, (previous, next) {
      if (previous != next) {
        expireSession();
      }
    });
    return ref.watch(authRepositoryProvider).restoreSession();
  }

  Future<void> login({required String email, required String password}) async {
    final user = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    ref.read(sessionExpiredProvider.notifier).clear();
    state = AsyncData(user);
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .register(name: name, email: email, phone: phone, password: password);
    ref.read(sessionExpiredProvider.notifier).clear();
    state = AsyncData(user);
  }

  Future<void> logout() async {
    _loggingOut = true;
    try {
      await ref.read(authRepositoryProvider).logout();
    } finally {
      _loggingOut = false;
    }
    ref.read(sessionExpiredProvider.notifier).clear();
    state = const AsyncData(null);
  }

  Future<void> expireSession() async {
    if (_expiring || _loggingOut || state.value == null) {
      return;
    }
    _expiring = true;
    try {
      await ref.read(authRepositoryProvider).clearSession();
    } catch (_) {
    } finally {
      ref.read(sessionExpiredProvider.notifier).markExpired();
      state = const AsyncData(null);
      _expiring = false;
    }
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .updateProfile(name: name, email: email, phone: phone);
    state = AsyncData(user);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthUser?>(
  AuthController.new,
);

final currentUserProvider = Provider<AuthUser?>((ref) {
  return ref.watch(authControllerProvider).value;
});
