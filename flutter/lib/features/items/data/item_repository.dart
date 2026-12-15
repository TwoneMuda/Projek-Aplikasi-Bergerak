import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_query.dart';

abstract interface class ItemRepository {
  Future<List<Item>> fetchItems(ItemQuery query);

  Future<Item?> fetchById(int id);

  Future<List<Item>> fetchMyItems();

  Future<Item> createItem(ItemDraft draft);

  Future<Item> updateItemStatus(int id, ItemStatus status);
}

abstract interface class CategoryRepository {
  Future<List<Category>> fetchCategories();
}
