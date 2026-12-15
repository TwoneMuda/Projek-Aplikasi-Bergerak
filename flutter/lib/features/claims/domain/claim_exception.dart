class ClaimException implements Exception {
  const ClaimException(this.message);

  final String message;

  @override
  String toString() => message;
}
