enum CategoryKind { electronics, bag, key, document, clothing, other }

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.kind,
  });

  final int id;
  final String name;
  final CategoryKind kind;
}
