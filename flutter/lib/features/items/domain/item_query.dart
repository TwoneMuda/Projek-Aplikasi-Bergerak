import 'package:laporin/features/items/domain/item.dart';

class ItemQuery {
  const ItemQuery({this.type, this.categoryId, this.search = ''});

  final ItemType? type;
  final int? categoryId;
  final String search;

  bool get hasFilter =>
      type != null || categoryId != null || search.trim().isNotEmpty;

  @override
  bool operator ==(Object other) {
    return other is ItemQuery &&
        other.type == type &&
        other.categoryId == categoryId &&
        other.search == search;
  }

  @override
  int get hashCode => Object.hash(type, categoryId, search);
}
