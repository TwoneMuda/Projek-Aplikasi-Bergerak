import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/features/auth/data/mock_auth_repository.dart';
import 'package:laporin/features/auth/domain/auth_exception.dart';

import '../helpers/auth_test_helpers.dart';

void main() {
  late MemoryStorage storage;
  late MockAuthRepository repository;

  MockAuthRepository createRepository() {
    return MockAuthRepository(
      storage: storage,
      latency: Duration.zero,
      restoreLatency: Duration.zero,
    );
  }

  setUp(() {
    storage = MemoryStorage();
    repository = createRepository();
  });

  test('login dengan akun demo mengembalikan data pengguna', () async {
    final user = await repository.login(
      email: 'budi@example.com',
      password: 'password',
    );

    expect(user.id, 1);
    expect(user.name, 'Budi Santoso');
    expect(user.email, 'budi@example.com');
    expect(user.phone, '081234567801');
  });

  test('login tidak peka huruf besar dan spasi pada email', () async {
    final user = await repository.login(
      email: '  BUDI@Example.com ',
      password: 'password',
    );

    expect(user.email, 'budi@example.com');
  });

  test('login dengan password salah ditolak', () async {
    await expectLater(
      repository.login(email: 'budi@example.com', password: 'salah'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Email atau password salah',
        ),
      ),
    );
    expect(await repository.restoreSession(), isNull);
  });

  test('login dengan email belum terdaftar ditolak', () async {
    await expectLater(
      repository.login(email: 'tidak.ada@example.com', password: 'password'),
      throwsA(isA<AuthException>()),
    );
  });

  test('sesi tersimpan setelah login dan bisa dipulihkan', () async {
    final user = await repository.login(
      email: 'siti@example.com',
      password: 'password',
    );

    final restored = await createRepository().restoreSession();

    expect(restored, isNotNull);
    expect(restored!.id, user.id);
    expect(restored.name, 'Siti Rahayu');
    expect(restored.email, 'siti@example.com');
  });

  test('logout menghapus sesi', () async {
    await repository.login(email: 'budi@example.com', password: 'password');
    await repository.logout();

    expect(await repository.restoreSession(), isNull);
  });

  test('registrasi membuat akun baru dan langsung masuk', () async {
    final user = await repository.register(
      name: 'Rina Anggraini',
      email: 'rina@example.com',
      phone: '081299998888',
      password: 'rahasia123',
    );

    expect(user.name, 'Rina Anggraini');
    expect(user.email, 'rina@example.com');
    expect(user.phone, '081299998888');

    final restored = await repository.restoreSession();
    expect(restored?.email, 'rina@example.com');
  });

  test(
    'akun hasil registrasi bisa dipakai masuk lagi setelah keluar',
    () async {
      await repository.register(
        name: 'Rina Anggraini',
        email: 'rina@example.com',
        phone: '081299998888',
        password: 'rahasia123',
      );
      await repository.logout();

      final user = await repository.login(
        email: 'rina@example.com',
        password: 'rahasia123',
      );

      expect(user.name, 'Rina Anggraini');
    },
  );

  test(
    'akun hasil registrasi tetap tersimpan untuk sesi aplikasi baru',
    () async {
      await repository.register(
        name: 'Rina Anggraini',
        email: 'rina@example.com',
        phone: '081299998888',
        password: 'rahasia123',
      );
      await repository.logout();

      final user = await createRepository().login(
        email: 'rina@example.com',
        password: 'rahasia123',
      );

      expect(user.email, 'rina@example.com');
    },
  );

  test('registrasi dengan email yang sudah terdaftar ditolak', () async {
    await expectLater(
      repository.register(
        name: 'Budi Lain',
        email: 'BUDI@example.com',
        phone: '081211112222',
        password: 'password',
      ),
      throwsA(
        isA<AuthException>()
            .having((error) => error.field, 'field', 'email')
            .having(
              (error) => error.message,
              'message',
              'Email sudah terdaftar',
            ),
      ),
    );
  });

  test('sesi rusak diabaikan dan dibersihkan', () async {
    await storage.write(MockAuthRepository.sessionKey, '{bukan json');

    expect(await repository.restoreSession(), isNull);
    expect(await storage.read(MockAuthRepository.sessionKey), isNull);
  });

  test('ubah profil akun demo tersimpan di sesi dan akun', () async {
    await repository.login(email: 'budi@example.com', password: 'password');

    final updated = await repository.updateProfile(
      name: 'Budi Pratama',
      email: 'Budi.Pratama@example.com',
      phone: '081200001111',
    );

    expect(updated.id, 1);
    expect(updated.name, 'Budi Pratama');
    expect(updated.email, 'budi.pratama@example.com');
    expect(updated.phone, '081200001111');

    final restored = await createRepository().restoreSession();
    expect(restored?.name, 'Budi Pratama');
    expect(restored?.email, 'budi.pratama@example.com');

    await repository.logout();
    await expectLater(
      repository.login(email: 'budi@example.com', password: 'password'),
      throwsA(isA<AuthException>()),
    );
    final loggedIn = await createRepository().login(
      email: 'budi.pratama@example.com',
      password: 'password',
    );
    expect(loggedIn.name, 'Budi Pratama');

    final siti = await repository.login(
      email: 'siti@example.com',
      password: 'password',
    );
    expect(siti.name, 'Siti Rahayu');
  });

  test('ubah profil akun hasil registrasi tersimpan', () async {
    await repository.register(
      name: 'Rina Anggraini',
      email: 'rina@example.com',
      phone: '081299998888',
      password: 'rahasia123',
    );
    await repository.updateProfile(
      name: 'Rina Anggraini Putri',
      email: 'rina.putri@example.com',
      phone: '081277776666',
    );
    await repository.logout();

    final loggedIn = await createRepository().login(
      email: 'rina.putri@example.com',
      password: 'rahasia123',
    );
    expect(loggedIn.name, 'Rina Anggraini Putri');
    expect(loggedIn.phone, '081277776666');
  });

  test('ubah profil menolak email milik akun lain', () async {
    await repository.login(email: 'budi@example.com', password: 'password');

    await expectLater(
      repository.updateProfile(
        name: 'Budi Santoso',
        email: 'SITI@example.com',
        phone: '081234567801',
      ),
      throwsA(
        isA<AuthException>()
            .having((error) => error.field, 'field', 'email')
            .having(
              (error) => error.message,
              'message',
              'Email sudah terdaftar',
            ),
      ),
    );

    final sameEmail = await repository.updateProfile(
      name: 'Budi Santoso',
      email: 'BUDI@example.com',
      phone: '081234567801',
    );
    expect(sameEmail.email, 'budi@example.com');
  });

  test('ubah profil tanpa sesi ditolak', () async {
    await expectLater(
      repository.updateProfile(
        name: 'Tanpa Sesi',
        email: 'tanpa@example.com',
        phone: '081200000000',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Sesi berakhir, silakan masuk lagi',
        ),
      ),
    );
  });

  test('ganti password memverifikasi password lama dan tersimpan', () async {
    await repository.login(email: 'budi@example.com', password: 'password');

    await expectLater(
      repository.changePassword(
        currentPassword: 'salah',
        newPassword: 'rahasia456',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.field,
          'field',
          'currentPassword',
        ),
      ),
    );
    await expectLater(
      repository.changePassword(
        currentPassword: 'password',
        newPassword: 'password',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.field,
          'field',
          'newPassword',
        ),
      ),
    );

    await repository.changePassword(
      currentPassword: 'password',
      newPassword: 'rahasia456',
    );
    await repository.logout();

    await expectLater(
      repository.login(email: 'budi@example.com', password: 'password'),
      throwsA(isA<AuthException>()),
    );
    final loggedIn = await createRepository().login(
      email: 'budi@example.com',
      password: 'rahasia456',
    );
    expect(loggedIn.id, 1);
  });

  test('ganti password akun hasil registrasi tersimpan', () async {
    await repository.register(
      name: 'Rina Anggraini',
      email: 'rina@example.com',
      phone: '081299998888',
      password: 'rahasia123',
    );
    await repository.changePassword(
      currentPassword: 'rahasia123',
      newPassword: 'rahasia456',
    );
    await repository.logout();

    final loggedIn = await createRepository().login(
      email: 'rina@example.com',
      password: 'rahasia456',
    );
    expect(loggedIn.email, 'rina@example.com');
  });

  test('ganti password tanpa sesi ditolak', () async {
    await expectLater(
      repository.changePassword(
        currentPassword: 'password',
        newPassword: 'rahasia456',
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('data override rusak diabaikan', () async {
    await storage.write('laporin.auth.overrides', '{rusak');

    final user = await repository.login(
      email: 'budi@example.com',
      password: 'password',
    );
    expect(user.name, 'Budi Santoso');
  });
}
