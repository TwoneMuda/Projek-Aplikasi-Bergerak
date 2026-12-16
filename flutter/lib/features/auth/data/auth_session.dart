import 'dart:convert';

import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

const authSessionKey = 'laporin.auth.session';

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final AuthUser user;
}

Future<AuthSession?> readAuthSession(KeyValueStorage storage) async {
  final raw = await storage.read(authSessionKey);
  if (raw == null || raw.isEmpty) {
    return null;
  }
  try {
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) {
      return null;
    }
    final token = data['token'];
    final user = data['user'];
    if (token is! String || token.isEmpty || user is! Map<String, dynamic>) {
      return null;
    }
    return AuthSession(token: token, user: AuthUser.fromJson(user));
  } catch (_) {
    return null;
  }
}

Future<String?> readAuthToken(KeyValueStorage storage) async {
  final session = await readAuthSession(storage);
  return session?.token;
}

Future<void> writeAuthSession(
  KeyValueStorage storage, {
  required String token,
  required AuthUser user,
}) {
  return storage.write(
    authSessionKey,
    jsonEncode({'token': token, 'user': user.toJson()}),
  );
}
