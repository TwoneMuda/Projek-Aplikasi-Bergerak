import 'dart:convert';

import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/data/auth_session.dart';
import 'package:laporin/features/auth/domain/auth_exception.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    required this.storage,
    this.latency = const Duration(milliseconds: 650),
    this.restoreLatency = const Duration(milliseconds: 300),
  });

  static const sessionKey = authSessionKey;
  static const _accountsKey = 'laporin.auth.accounts';
  static const _overridesKey = 'laporin.auth.overrides';

  static const _seedAccounts = [
    _Account(
      id: 1,
      name: 'Budi Santoso',
      email: 'budi@example.com',
      phone: '081234567801',
      password: 'password',
    ),
    _Account(
      id: 2,
      name: 'Siti Rahayu',
      email: 'siti@example.com',
      phone: '081234567802',
      password: 'password',
    ),
    _Account(
      id: 3,
      name: 'Andi Wijaya',
      email: 'andi@example.com',
      phone: '081234567803',
      password: 'password',
    ),
    _Account(
      id: 4,
      name: 'Dewi Lestari',
      email: 'dewi@example.com',
      phone: '081234567804',
      password: 'password',
    ),
  ];

  final KeyValueStorage storage;
  final Duration latency;
  final Duration restoreLatency;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    await _wait(latency);

    final accounts = await _loadAccounts();
    final normalizedEmail = _normalizeEmail(email);
    _Account? match;
    for (final account in accounts) {
      if (account.email == normalizedEmail) {
        match = account;
        break;
      }
    }

    if (match == null || match.password != password) {
      throw const AuthException('Email atau password salah');
    }

    await _saveSession(match.user);
    return match.user;
  }

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    await _wait(latency);

    final normalizedEmail = _normalizeEmail(email);
    final accounts = await _loadAccounts();
    if (accounts.any((account) => account.email == normalizedEmail)) {
      throw const AuthException('Email sudah terdaftar', field: 'email');
    }

    var lastId = 0;
    for (final account in accounts) {
      if (account.id > lastId) {
        lastId = account.id;
      }
    }

    final account = _Account(
      id: lastId + 1,
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      password: password,
    );

    final registered = await _loadRegisteredAccounts()
      ..add(account);
    await storage.write(
      _accountsKey,
      jsonEncode([for (final item in registered) item.toJson()]),
    );
    await _saveSession(account.user);
    return account.user;
  }

  @override
  Future<AuthUser?> restoreSession() async {
    await _wait(restoreLatency);

    final raw = await storage.read(sessionKey);
    if (raw == null) {
      return null;
    }

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final token = data['token'];
      final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
      if (token is! String || token.isEmpty) {
        await storage.delete(sessionKey);
        return null;
      }
      return user;
    } catch (_) {
      await storage.delete(sessionKey);
      return null;
    }
  }

  @override
  Future<void> logout() async {
    await _wait(latency);
    await storage.delete(sessionKey);
  }

  @override
  Future<void> clearSession() => storage.delete(sessionKey);

  @override
  Future<AuthUser> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    await _wait(latency);

    final account = await _requireAccount();
    final normalizedEmail = _normalizeEmail(email);
    final accounts = await _loadAccounts();
    final emailTaken = accounts.any(
      (item) => item.email == normalizedEmail && item.id != account.id,
    );
    if (emailTaken) {
      throw const AuthException('Email sudah terdaftar', field: 'email');
    }

    final updated = account.copyWith(
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
    );
    await _persistAccount(updated);
    await _updateSessionUser(updated.user);
    return updated.user;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _wait(latency);

    final account = await _requireAccount();
    if (account.password != currentPassword) {
      throw const AuthException(
        'Password saat ini salah',
        field: 'currentPassword',
      );
    }
    if (newPassword == currentPassword) {
      throw const AuthException(
        'Password baru tidak boleh sama dengan password saat ini',
        field: 'newPassword',
      );
    }

    await _persistAccount(account.copyWith(password: newPassword));
  }

  Future<void> _wait(Duration duration) async {
    if (duration > Duration.zero) {
      await Future<void>.delayed(duration);
    }
  }

  Future<_Account> _requireAccount() async {
    final user = await _readSessionUser();
    if (user == null) {
      throw const AuthException('Sesi berakhir, silakan masuk lagi');
    }
    final accounts = await _loadAccounts();
    for (final account in accounts) {
      if (account.id == user.id) {
        return account;
      }
    }
    throw const AuthException('Sesi berakhir, silakan masuk lagi');
  }

  Future<AuthUser?> _readSessionUser() async {
    final raw = await storage.read(sessionKey);
    if (raw == null) {
      return null;
    }
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final token = data['token'];
      if (token is! String || token.isEmpty) {
        return null;
      }
      return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveSession(AuthUser user, {String? token}) async {
    final value =
        token ?? 'mock-${user.id}-${DateTime.now().microsecondsSinceEpoch}';
    await storage.write(
      sessionKey,
      jsonEncode({'token': value, 'user': user.toJson()}),
    );
  }

  Future<void> _updateSessionUser(AuthUser user) async {
    String? token;
    final raw = await storage.read(sessionKey);
    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final current = data['token'];
        if (current is String && current.isNotEmpty) {
          token = current;
        }
      } catch (_) {}
    }
    await _saveSession(user, token: token);
  }

  Future<void> _persistAccount(_Account account) async {
    final registered = await _loadRegisteredAccounts();
    final index = registered.indexWhere((item) => item.id == account.id);
    if (index >= 0) {
      registered[index] = account;
      await storage.write(
        _accountsKey,
        jsonEncode([for (final item in registered) item.toJson()]),
      );
      return;
    }

    final overrides = await _loadOverrides();
    overrides[account.id] = account;
    await storage.write(
      _overridesKey,
      jsonEncode({
        for (final entry in overrides.entries)
          '${entry.key}': entry.value.toJson(),
      }),
    );
  }

  Future<List<_Account>> _loadAccounts() async {
    final registered = await _loadRegisteredAccounts();
    final overrides = await _loadOverrides();
    return [
      for (final seed in _seedAccounts) overrides[seed.id] ?? seed,
      ...registered,
    ];
  }

  Future<Map<int, _Account>> _loadOverrides() async {
    final raw = await storage.read(_overridesKey);
    if (raw == null) {
      return {};
    }

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final overrides = <int, _Account>{};
      for (final entry in data.entries) {
        final id = int.tryParse(entry.key);
        final account = _Account.tryParse(entry.value);
        if (id != null && account != null && account.id == id) {
          overrides[id] = account;
        }
      }
      return overrides;
    } catch (_) {
      return {};
    }
  }

  Future<List<_Account>> _loadRegisteredAccounts() async {
    final raw = await storage.read(_accountsKey);
    if (raw == null) {
      return [];
    }

    try {
      final data = jsonDecode(raw) as List<dynamic>;
      return [for (final entry in data) ?_Account.tryParse(entry)];
    } catch (_) {
      return [];
    }
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();
}

class _Account {
  const _Account({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
  });

  final int id;
  final String name;
  final String email;
  final String phone;
  final String password;

  AuthUser get user => AuthUser(id: id, name: name, email: email, phone: phone);

  _Account copyWith({
    String? name,
    String? email,
    String? phone,
    String? password,
  }) {
    return _Account(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
    };
  }

  static _Account? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      return null;
    }
    final id = raw['id'];
    final name = raw['name'];
    final email = raw['email'];
    final phone = raw['phone'];
    final password = raw['password'];
    if (id is! int ||
        name is! String ||
        email is! String ||
        phone is! String ||
        password is! String) {
      return null;
    }
    return _Account(
      id: id,
      name: name,
      email: email,
      phone: phone,
      password: password,
    );
  }
}
