import 'package:laporin/core/errors/app_exception.dart';

class ItemException implements AppException {
  const ItemException(this.message, {this.fieldErrors = const {}});

  @override
  final String message;
  final Map<String, String> fieldErrors;

  String? errorFor(String field) => fieldErrors[field];

  @override
  String toString() => message;
}
