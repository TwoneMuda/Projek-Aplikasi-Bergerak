import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/features/auth/presentation/auth_validators.dart';

void main() {
  test('validasi nama', () {
    expect(validateName(''), 'Nama wajib diisi');
    expect(validateName('   '), 'Nama wajib diisi');
    expect(validateName('Budi Santoso'), isNull);
  });

  test('validasi email', () {
    expect(validateEmail(''), 'Email wajib diisi');
    expect(validateEmail('budi'), 'Format email tidak valid');
    expect(validateEmail('budi@example'), 'Format email tidak valid');
    expect(validateEmail('budi@example.com'), isNull);
  });

  test('validasi nomor telepon', () {
    expect(validatePhone(''), 'Nomor telepon wajib diisi');
    expect(validatePhone('081234567801'), isNull);
    expect(
      validatePhone('081234567801081234567801'),
      'Nomor telepon maksimal 20 karakter',
    );
  });

  test('validasi password', () {
    expect(validatePassword(''), 'Password wajib diisi');
    expect(validatePassword('1234567'), 'Password minimal 8 karakter');
    expect(validatePassword('12345678'), isNull);
  });

  test('validasi konfirmasi password', () {
    expect(
      validatePasswordConfirmation('', 'password'),
      'Konfirmasi password wajib diisi',
    );
    expect(
      validatePasswordConfirmation('password1', 'password'),
      'Konfirmasi password tidak cocok',
    );
    expect(validatePasswordConfirmation('password', 'password'), isNull);
  });
}
