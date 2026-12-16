import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';

Category categoryFromJson(Map<String, dynamic> json) {
  final name = json['name'] as String? ?? 'Lainnya';
  return Category(id: json['id'] as int, name: name, kind: _categoryKind(name));
}

CategoryKind _categoryKind(String name) {
  return switch (name.toLowerCase()) {
    'elektronik' || 'hp' => CategoryKind.electronics,
    'dompet' || 'tas' || 'dompet & tas' => CategoryKind.bag,
    'kunci' => CategoryKind.key,
    'dokumen' => CategoryKind.document,
    'pakaian' => CategoryKind.clothing,
    _ => CategoryKind.other,
  };
}

Item itemFromJson(Map<String, dynamic> json) {
  final rawCategory = json['category'];
  final category = rawCategory is Map<String, dynamic>
      ? categoryFromJson(rawCategory)
      : Category(
          id: json['category_id'] as int? ?? 0,
          name: 'Lainnya',
          kind: CategoryKind.other,
        );
  final rawUser = json['user'];
  final user = rawUser is Map<String, dynamic> ? rawUser : null;
  final imageUrl = json['image_url'];

  return Item(
    id: json['id'] as int,
    type: ItemType.values.byName(json['type'] as String),
    title: json['title'] as String,
    description: json['description'] as String,
    location: json['location'] as String,
    date: DateTime.parse(json['date'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    status: ItemStatus.values.byName(json['status'] as String),
    category: category,
    reporterId: user?['id'] as int? ?? json['user_id'] as int,
    reporterName: user?['name'] as String? ?? 'Pengguna',
    imageUrl: imageUrl is String && imageUrl.isNotEmpty ? imageUrl : null,
  );
}
