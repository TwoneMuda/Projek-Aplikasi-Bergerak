import 'package:laporin/core/errors/app_exception.dart';

class ClaimException implements AppException {
  const ClaimException(this.message, {this.fieldErrors = const {}});

  @override
  final String message;
  final Map<String, String> fieldErrors;

  String? errorFor(String field) => fieldErrors[field];

  @override
  String toString() => message;
}
