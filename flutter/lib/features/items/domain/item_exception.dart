class ItemException implements Exception {
  const ItemException(this.message);

  final String message;

  @override
  String toString() => message;
}
