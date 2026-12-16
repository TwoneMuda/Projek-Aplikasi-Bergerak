import 'package:laporin/core/errors/app_exception.dart';

class AuthException implements AppException {
  const AuthException(this.message, {this.field, this.fieldErrors = const {}});

  @override
  final String message;
  final String? field;
  final Map<String, String> fieldErrors;

  Map<String, String> get allFieldErrors {
    return {
      ...fieldErrors,
      if (field != null && !fieldErrors.containsKey(field)) field!: message,
    };
  }

  @override
  String toString() => message;
}
