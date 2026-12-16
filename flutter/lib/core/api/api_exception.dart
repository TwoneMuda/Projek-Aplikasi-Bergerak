import 'package:laporin/core/errors/app_exception.dart';

class ApiException implements AppException {
  const ApiException(this.message, {this.statusCode, this.errors = const {}});

  @override
  final String message;
  final int? statusCode;
  final Map<String, dynamic> errors;

  Map<String, String> get fieldErrors {
    final result = <String, String>{};
    for (final entry in errors.entries) {
      final message = _firstMessage(entry.value);
      if (message != null) {
        result[entry.key] = message;
      }
    }
    return result;
  }

  String? errorFor(String field) => fieldErrors[field];

  static String? _firstMessage(Object? value) {
    if (value is List && value.isNotEmpty) {
      return value.first.toString();
    }
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return null;
  }

  @override
  String toString() => message;
}
