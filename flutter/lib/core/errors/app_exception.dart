abstract interface class AppException implements Exception {
  String get message;
}

String errorMessageFrom(Object? error, {required String fallback}) {
  if (error is AppException) {
    final message = error.message.trim();
    if (message.isNotEmpty) {
      return message;
    }
  }
  return fallback;
}
