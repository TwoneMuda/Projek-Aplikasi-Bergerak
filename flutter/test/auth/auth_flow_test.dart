import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laporin/app/app.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/data/auth_repository.dart';
import 'package:laporin/features/auth/data/mock_auth_repository.dart';
import 'package:laporin/features/auth/domain/auth_exception.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

import '../helpers/auth_test_helpers.dart';

class _RegisterFieldErrorRepository implements AuthRepository {
  @override
  Future<AuthUser?> restoreSession() async => null;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    throw const AuthException('Email atau password salah');
  }

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    throw const AuthException(
      'Email sudah terdaftar',
      field: 'email',
      fieldErrors: {
        'name': 'Nama tidak valid',
        'email': 'Email sudah terdaftar',
        'phone': 'Nomor telepon tidak valid',
        'passwordConfirmation': 'Konfirmasi password tidak cocok',
      },
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<void> clearSession() async {}

  @override
  Future<AuthUser> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  MockAuthRepository createRepository(MemoryStorage storage) {
    return MockAuthRepository(
      storage: storage,
      latency: Duration.zero,
      restoreLatency: Duration.zero,
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    MemoryStorage? storage,
    AuthRepository? authRepository,
  }) async {
    final store = storage ?? MemoryStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(
            authRepository ?? createRepository(store),
          ),
          ...mockCatalogOverrides(),
          ...mockClaimOverrides(),
        ],
        child: const LaporinApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enterField(
    WidgetTester tester,
    Finder field,
    String value,
  ) async {
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, value);
  }

  Future<void> tapButton(WidgetTester tester, Finder button) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan halaman masuk saat belum ada sesi', (tester) async {
    await pumpApp(tester);

    expect(find.text('Masuk ke Laporin'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    expect(find.text('Laporan terbaru'), findsNothing);
  });

  testWidgets('validasi field kosong pada halaman masuk', (tester) async {
    await pumpApp(tester);

    await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('password salah menampilkan pesan kesalahan', (tester) async {
    await pumpApp(tester);

    await enterField(
      tester,
      find.byType(TextFormField).at(0),
      'budi@example.com',
    );
    await enterField(
      tester,
      find.byType(TextFormField).at(1),
      'password-salah',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));

    expect(find.text('Email atau password salah'), findsOneWidget);
    expect(find.text('Masuk ke Laporin'), findsOneWidget);
  });

  testWidgets('masuk dengan akun demo lalu keluar', (tester) async {
    final storage = MemoryStorage();
    await pumpApp(tester, storage: storage);

    await tapButton(tester, find.widgetWithText(TextButton, 'Isi'));
    await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));

    expect(find.text('Laporan terbaru'), findsOneWidget);
    expect(find.byTooltip('Akun saya'), findsOneWidget);

    await tester.tap(find.byTooltip('Akun saya'));
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar dari akun?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Laporin'), findsOneWidget);
    expect(await storage.read(MockAuthRepository.sessionKey), isNull);
  });

  testWidgets('sesi tersimpan langsung membuka beranda', (tester) async {
    final storage = MemoryStorage();
    await createRepository(storage)
        .login(email: 'siti@example.com', password: 'password');

    await pumpApp(tester, storage: storage);

    expect(find.text('Laporan terbaru'), findsOneWidget);
    expect(find.text('SR'), findsOneWidget);
    expect(find.text('Masuk ke Laporin'), findsNothing);
  });

  testWidgets('validasi field kosong pada halaman daftar', (tester) async {
    await pumpApp(tester);

    await tapButton(tester, find.widgetWithText(TextButton, 'Daftar'));

    expect(find.text('Buat akun baru'), findsOneWidget);

    await tapButton(tester, find.widgetWithText(FilledButton, 'Daftar'));

    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(find.text('Konfirmasi password wajib diisi'), findsOneWidget);
  });

  testWidgets(
    'daftar dengan email terdaftar menampilkan error di field email',
    (tester) async {
      await pumpApp(tester);
      await tapButton(tester, find.widgetWithText(TextButton, 'Daftar'));

      final fields = find.byType(TextFormField);
      await enterField(tester, fields.at(0), 'Budi Lain');
      await enterField(tester, fields.at(1), 'budi@example.com');
      await enterField(tester, fields.at(2), '081211112222');
      await enterField(tester, fields.at(3), 'rahasia123');
      await enterField(tester, fields.at(4), 'rahasia123');

      await tapButton(tester, find.widgetWithText(FilledButton, 'Daftar'));

      expect(find.text('Email sudah terdaftar'), findsOneWidget);
      expect(find.text('Buat akun baru'), findsOneWidget);
    },
  );

  testWidgets(
    'daftar menampilkan error validasi server di field terkait dan menghapusnya saat diperbaiki',
    (tester) async {
      await pumpApp(tester, authRepository: _RegisterFieldErrorRepository());
      await tapButton(tester, find.widgetWithText(TextButton, 'Daftar'));

      final fields = find.byType(TextFormField);
      await enterField(tester, fields.at(0), 'Budi Lain');
      await enterField(tester, fields.at(1), 'budi@example.com');
      await enterField(tester, fields.at(2), '081211112222');
      await enterField(tester, fields.at(3), 'rahasia123');
      await enterField(tester, fields.at(4), 'rahasia123');

      await tapButton(tester, find.widgetWithText(FilledButton, 'Daftar'));

      expect(find.text('Nama tidak valid'), findsOneWidget);
      expect(find.text('Email sudah terdaftar'), findsOneWidget);
      expect(find.text('Nomor telepon tidak valid'), findsOneWidget);
      expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);

      await enterField(tester, fields.at(1), 'budi.baru@example.com');
      await tester.pumpAndSettle();

      expect(find.text('Email sudah terdaftar'), findsNothing);
      expect(find.text('Nama tidak valid'), findsOneWidget);
      expect(find.text('Nomor telepon tidak valid'), findsOneWidget);
      expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);
    },
  );

  testWidgets('daftar akun baru langsung masuk ke beranda', (tester) async {
    final storage = MemoryStorage();
    await pumpApp(tester, storage: storage);
    await tapButton(tester, find.widgetWithText(TextButton, 'Daftar'));

    final fields = find.byType(TextFormField);
    await enterField(tester, fields.at(0), 'Rina Anggraini');
    await enterField(tester, fields.at(1), 'rina@example.com');
    await enterField(tester, fields.at(2), '081299998888');
    await enterField(tester, fields.at(3), 'rahasia123');
    await enterField(tester, fields.at(4), 'rahasia123');

    await tapButton(tester, find.widgetWithText(FilledButton, 'Daftar'));

    expect(find.text('Laporan terbaru'), findsOneWidget);
    expect(find.text('RA'), findsOneWidget);

    final restored = await createRepository(storage).restoreSession();
    expect(restored?.email, 'rina@example.com');
  });
}
