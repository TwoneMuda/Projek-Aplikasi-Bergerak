class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.errors = const {}});

  final String message;
  final int? statusCode;
  final Map<String, dynamic> errors;

  String? errorFor(String field) {
    final value = errors[field];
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
