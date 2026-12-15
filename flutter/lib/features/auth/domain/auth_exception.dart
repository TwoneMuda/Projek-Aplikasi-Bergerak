class AuthException implements Exception {
  const AuthException(this.message, {this.field});

  final String message;
  final String? field;

  @override
  String toString() => message;
}
