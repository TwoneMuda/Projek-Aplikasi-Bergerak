import 'dart:convert';

import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/data/auth_storage.dart';
import 'package:laporin/features/auth/domain/auth_exception.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    required this.storage,
    this.latency = const Duration(milliseconds: 650),
    this.restoreLatency = const Duration(milliseconds: 300),
  });

  static const sessionKey = 'laporin.auth.session';
  static const _accountsKey = 'laporin.auth.accounts';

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

  final AuthStorage storage;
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

    final registered = await _loadRegisteredAccounts()..add(account);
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

  Future<void> _wait(Duration duration) async {
    if (duration > Duration.zero) {
      await Future<void>.delayed(duration);
    }
  }

  Future<void> _saveSession(AuthUser user) async {
    final token = 'mock-${user.id}-${DateTime.now().microsecondsSinceEpoch}';
    await storage.write(
      sessionKey,
      jsonEncode({'token': token, 'user': user.toJson()}),
    );
  }

  Future<List<_Account>> _loadAccounts() async {
    final registered = await _loadRegisteredAccounts();
    return [..._seedAccounts, ...registered];
  }

  Future<List<_Account>> _loadRegisteredAccounts() async {
    final raw = await storage.read(_accountsKey);
    if (raw == null) {
      return [];
    }

    try {
      final data = jsonDecode(raw) as List<dynamic>;
      return [
        for (final entry in data) ?_Account.tryParse(entry),
      ];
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

  AuthUser get user => AuthUser(
        id: id,
        name: name,
        email: email,
        phone: phone,
      );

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
