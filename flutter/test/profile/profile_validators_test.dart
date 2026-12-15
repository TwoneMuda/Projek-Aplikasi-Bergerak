import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/features/profile/presentation/profile_validators.dart';

void main() {
  test('password saat ini wajib diisi', () {
    expect(validateCurrentPassword(''), 'Password saat ini wajib diisi');
    expect(validateCurrentPassword(null), 'Password saat ini wajib diisi');
    expect(validateCurrentPassword('password'), isNull);
  });

  test('password baru wajib diisi dan minimal 8 karakter', () {
    expect(validateNewPassword('', 'password'), 'Password baru wajib diisi');
    expect(
      validateNewPassword('rahasia', 'password'),
      'Password baru minimal 8 karakter',
    );
    expect(validateNewPassword('rahasia456', 'password'), isNull);
  });

  test('password baru tidak boleh sama dengan password saat ini', () {
    expect(
      validateNewPassword('password', 'password'),
      'Password baru tidak boleh sama dengan password saat ini',
    );
    expect(validateNewPassword('password123', 'password'), isNull);
  });

  test('konfirmasi password baru harus cocok', () {
    expect(
      validateNewPasswordConfirmation('', 'rahasia456'),
      'Konfirmasi password baru wajib diisi',
    );
    expect(
      validateNewPasswordConfirmation('rahasia457', 'rahasia456'),
      'Konfirmasi password baru tidak cocok',
    );
    expect(validateNewPasswordConfirmation('rahasia456', 'rahasia456'), isNull);
  });
}
