final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) {
    return 'Nama wajib diisi';
  }
  if (name.length > 255) {
    return 'Nama maksimal 255 karakter';
  }
  return null;
}

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) {
    return 'Email wajib diisi';
  }
  if (!_emailPattern.hasMatch(email)) {
    return 'Format email tidak valid';
  }
  if (email.length > 255) {
    return 'Email maksimal 255 karakter';
  }
  return null;
}

String? validatePhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) {
    return 'Nomor telepon wajib diisi';
  }
  if (phone.length > 20) {
    return 'Nomor telepon maksimal 20 karakter';
  }
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) {
    return 'Password wajib diisi';
  }
  if (password.length < 8) {
    return 'Password minimal 8 karakter';
  }
  return null;
}

String? validatePasswordConfirmation(String? value, String password) {
  final confirmation = value ?? '';
  if (confirmation.isEmpty) {
    return 'Konfirmasi password wajib diisi';
  }
  if (confirmation != password) {
    return 'Konfirmasi password tidak cocok';
  }
  return null;
}
