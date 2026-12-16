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
import 'package:laporin/features/profile/data/theme_providers.dart';

import '../helpers/auth_test_helpers.dart';

class _FailingProfileRepository implements AuthRepository {
  static const _user = AuthUser(
    id: 1,
    name: 'Budi Santoso',
    email: 'budi@example.com',
    phone: '081234567801',
  );

  @override
  Future<AuthUser?> restoreSession() async => _user;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async => _user;

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async => _user;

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
    throw Exception('gagal');
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    throw Exception('gagal');
  }
}

class _FieldErrorProfileRepository implements AuthRepository {
  static const _user = AuthUser(
    id: 1,
    name: 'Budi Santoso',
    email: 'budi@example.com',
    phone: '081234567801',
  );

  @override
  Future<AuthUser?> restoreSession() async => _user;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async => _user;

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async => _user;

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
    throw const AuthException(
      'Email sudah terdaftar',
      field: 'email',
      fieldErrors: {
        'name': 'Nama tidak valid',
        'email': 'Email sudah terdaftar',
        'phone': 'Nomor telepon tidak valid',
      },
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    throw const AuthException(
      'Password saat ini salah',
      field: 'currentPassword',
      fieldErrors: {
        'currentPassword': 'Password saat ini salah',
        'newPassword':
            'Password baru tidak boleh sama dengan password saat ini',
        'passwordConfirmation': 'Konfirmasi password baru tidak cocok',
      },
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  MockAuthRepository createAuthRepository(MemoryStorage storage) {
    return MockAuthRepository(
      storage: storage,
      latency: Duration.zero,
      restoreLatency: Duration.zero,
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required MemoryStorage storage,
    AuthRepository? authRepository,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(
            authRepository ?? createAuthRepository(storage),
          ),
          ...mockCatalogOverrides(),
          ...mockClaimOverrides(),
        ],
        child: const LaporinApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<MemoryStorage> signedInStorage({
    String email = 'budi@example.com',
  }) async {
    final storage = MemoryStorage();
    await createAuthRepository(storage)
        .login(email: email, password: 'password');
    return storage;
  }

  Future<void> enterField(
    WidgetTester tester,
    Finder field,
    String value,
  ) async {
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, value);
    await tester.pump();
  }

  Future<void> tapButton(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openProfile(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Akun saya'));
    await tester.pumpAndSettle();
  }

  Future<void> flushSnackBars(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('halaman profil menampilkan data diri dan pengaturan', (
    tester,
  ) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);
    await openProfile(tester);

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);
    expect(find.text('081234567801'), findsOneWidget);
    expect(find.text('Data diri'), findsOneWidget);
    expect(find.text('Ubah data diri'), findsOneWidget);
    expect(find.text('Keamanan'), findsOneWidget);
    expect(find.text('Ganti password'), findsOneWidget);
    expect(find.text('Pengaturan aplikasi'), findsOneWidget);
    expect(find.text('Tema tampilan'), findsOneWidget);
    expect(find.text('Sistem'), findsOneWidget);
    expect(find.text('Terang'), findsOneWidget);
    expect(find.text('Gelap'), findsOneWidget);
    expect(find.text('Akun'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Keluar'), findsOneWidget);
    expect(find.text('Laporin · Versi 1.0.0'), findsOneWidget);

    final segmented = tester.widget<SegmentedButton<ThemeMode>>(
      find.byType(SegmentedButton<ThemeMode>),
    );
    expect(segmented.selected, {ThemeMode.system});
  });

  testWidgets('mengubah data diri memperbarui profil, header, dan sesi', (
    tester,
  ) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);
    await openProfile(tester);

    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Ubah data diri'),
    );

    expect(find.text('Ubah data diri'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(0))
          .controller
          ?.text,
      'Budi Santoso',
    );

    await enterField(tester, find.byType(TextFormField).at(0), 'Budi Pratama');
    await enterField(
      tester,
      find.byType(TextFormField).at(1),
      'budi.pratama@example.com',
    );
    await enterField(tester, find.byType(TextFormField).at(2), '081200001111');
    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Simpan perubahan'),
    );

    expect(find.text('Data diri diperbarui'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Budi Pratama'), findsOneWidget);
    expect(find.text('budi.pratama@example.com'), findsOneWidget);
    expect(find.text('081200001111'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsNothing);
    expect(find.text('budi@example.com'), findsNothing);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan terbaru'), findsOneWidget);
    expect(find.text('BP'), findsOneWidget);
    await flushSnackBars(tester);

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, storage: storage);
    await openProfile(tester);

    expect(find.text('Budi Pratama'), findsOneWidget);
    expect(find.text('budi.pratama@example.com'), findsOneWidget);
    expect(find.text('081200001111'), findsOneWidget);
  });

  testWidgets(
    'email yang sudah dipakai akun lain ditolak saat ubah data diri',
    (tester) async {
      final storage = await signedInStorage();
      await pumpApp(tester, storage: storage);
      await openProfile(tester);
      await tapButton(
        tester,
        find.widgetWithText(FilledButton, 'Ubah data diri'),
      );

      await enterField(
        tester,
        find.byType(TextFormField).at(1),
        'siti@example.com',
      );
      await tapButton(
        tester,
        find.widgetWithText(FilledButton, 'Simpan perubahan'),
      );

      expect(find.text('Email sudah terdaftar'), findsOneWidget);
      expect(find.text('Ubah data diri'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('budi@example.com'), findsOneWidget);
    },
  );

  testWidgets(
    'mengganti password dengan validasi lalu masuk dengan password baru',
    (tester) async {
      final storage = await signedInStorage();
      await pumpApp(tester, storage: storage);
      await openProfile(tester);

      await tapButton(tester, find.text('Ganti password'));
      expect(find.text('Ganti password'), findsOneWidget);

      final save = find.widgetWithText(FilledButton, 'Simpan password');
      await tapButton(tester, save);

      expect(find.text('Password saat ini wajib diisi'), findsOneWidget);
      expect(find.text('Password baru wajib diisi'), findsOneWidget);
      expect(find.text('Konfirmasi password baru wajib diisi'), findsOneWidget);

      await enterField(tester, find.byType(TextFormField).at(0), 'salah');
      await enterField(tester, find.byType(TextFormField).at(1), 'rahasia456');
      await enterField(tester, find.byType(TextFormField).at(2), 'rahasia456');
      await tapButton(tester, save);
      expect(find.text('Password saat ini salah'), findsOneWidget);

      await enterField(tester, find.byType(TextFormField).at(0), 'password');
      await enterField(tester, find.byType(TextFormField).at(1), 'password');
      await enterField(tester, find.byType(TextFormField).at(2), 'password');
      await tapButton(tester, save);
      expect(
        find.text('Password baru tidak boleh sama dengan password saat ini'),
        findsOneWidget,
      );

      await enterField(tester, find.byType(TextFormField).at(1), 'rahasia456');
      await enterField(tester, find.byType(TextFormField).at(2), 'rahasia455');
      await tapButton(tester, save);
      expect(find.text('Konfirmasi password baru tidak cocok'), findsOneWidget);

      await enterField(tester, find.byType(TextFormField).at(2), 'rahasia456');
      await tapButton(tester, save);

      expect(find.text('Password berhasil diganti'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);

      await tapButton(tester, find.widgetWithText(OutlinedButton, 'Keluar'));
      expect(find.text('Keluar dari akun?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Laporin'), findsOneWidget);

      await enterField(
        tester,
        find.byType(TextFormField).at(0),
        'budi@example.com',
      );
      await enterField(tester, find.byType(TextFormField).at(1), 'password');
      await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));
      expect(find.text('Email atau password salah'), findsOneWidget);

      await enterField(tester, find.byType(TextFormField).at(1), 'rahasia456');
      await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));
      expect(find.text('Laporan terbaru'), findsOneWidget);
      await flushSnackBars(tester);
    },
  );

  testWidgets('pengaturan tema gelap dan terang tersimpan', (tester) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);
    await openProfile(tester);

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.system);

    await tapButton(tester, find.text('Gelap'));
    expect(app().themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('Profil'))).brightness,
      Brightness.dark,
    );
    expect(await storage.read(ThemeController.storageKey), 'dark');

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, storage: storage);
    expect(app().themeMode, ThemeMode.dark);

    await openProfile(tester);
    final segmented = tester.widget<SegmentedButton<ThemeMode>>(
      find.byType(SegmentedButton<ThemeMode>),
    );
    expect(segmented.selected, {ThemeMode.dark});

    await tapButton(tester, find.text('Terang'));
    expect(app().themeMode, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.text('Profil'))).brightness,
      Brightness.light,
    );
    expect(await storage.read(ThemeController.storageKey), 'light');

    await tapButton(tester, find.text('Sistem'));
    expect(app().themeMode, ThemeMode.system);
    expect(await storage.read(ThemeController.storageKey), 'system');
  });

  testWidgets('kegagalan menyimpan profil dan password menampilkan pesan', (
    tester,
  ) async {
    await pumpApp(
      tester,
      storage: MemoryStorage(),
      authRepository: _FailingProfileRepository(),
    );
    await openProfile(tester);
    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Ubah data diri'),
    );

    await enterField(tester, find.byType(TextFormField).at(0), 'Budi Baru');
    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Simpan perubahan'),
    );

    expect(find.text('Gagal menyimpan perubahan. Coba lagi.'), findsOneWidget);
    expect(find.text('Ubah data diri'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Ganti password'));

    await enterField(tester, find.byType(TextFormField).at(0), 'password');
    await enterField(tester, find.byType(TextFormField).at(1), 'rahasia456');
    await enterField(tester, find.byType(TextFormField).at(2), 'rahasia456');
    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Simpan password'),
    );

    expect(find.text('Gagal mengganti password. Coba lagi.'), findsOneWidget);
    expect(find.text('Ganti password'), findsOneWidget);
  });

  testWidgets(
    'error validasi server profil dan password tampil di field terkait',
    (tester) async {
      await pumpApp(
        tester,
        storage: MemoryStorage(),
        authRepository: _FieldErrorProfileRepository(),
      );
      await openProfile(tester);
      await tapButton(
        tester,
        find.widgetWithText(FilledButton, 'Ubah data diri'),
      );

      await enterField(tester, find.byType(TextFormField).at(0), 'Budi Baru');
      await tapButton(
        tester,
        find.widgetWithText(FilledButton, 'Simpan perubahan'),
      );

      expect(find.text('Nama tidak valid'), findsOneWidget);
      expect(find.text('Email sudah terdaftar'), findsOneWidget);
      expect(find.text('Nomor telepon tidak valid'), findsOneWidget);
      expect(find.text('Ubah data diri'), findsOneWidget);

      await enterField(tester, find.byType(TextFormField).at(0), 'Budi');
      await tester.pumpAndSettle();

      expect(find.text('Nama tidak valid'), findsNothing);
      expect(find.text('Email sudah terdaftar'), findsOneWidget);
      expect(find.text('Nomor telepon tidak valid'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      await tapButton(tester, find.text('Ganti password'));

      await enterField(tester, find.byType(TextFormField).at(0), 'password');
      await enterField(tester, find.byType(TextFormField).at(1), 'rahasia456');
      await enterField(tester, find.byType(TextFormField).at(2), 'rahasia456');
      await tapButton(
        tester,
        find.widgetWithText(FilledButton, 'Simpan password'),
      );

      expect(find.text('Password saat ini salah'), findsOneWidget);
      expect(
        find.text('Password baru tidak boleh sama dengan password saat ini'),
        findsOneWidget,
      );
      expect(find.text('Konfirmasi password baru tidak cocok'), findsOneWidget);
      expect(find.text('Ganti password'), findsOneWidget);
    },
  );
}
