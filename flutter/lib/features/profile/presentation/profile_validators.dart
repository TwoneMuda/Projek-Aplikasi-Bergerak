String? validateCurrentPassword(String? value) {
  if ((value ?? '').isEmpty) {
    return 'Password saat ini wajib diisi';
  }
  return null;
}

String? validateNewPassword(String? value, String currentPassword) {
  final password = value ?? '';
  if (password.isEmpty) {
    return 'Password baru wajib diisi';
  }
  if (password.length < 8) {
    return 'Password baru minimal 8 karakter';
  }
  if (password == currentPassword) {
    return 'Password baru tidak boleh sama dengan password saat ini';
  }
  return null;
}

String? validateNewPasswordConfirmation(String? value, String password) {
  final confirmation = value ?? '';
  if (confirmation.isEmpty) {
    return 'Konfirmasi password baru wajib diisi';
  }
  if (confirmation != password) {
    return 'Konfirmasi password baru tidak cocok';
  }
  return null;
}
