import 'package:laporin/features/items/data/item_repository.dart';
import 'package:laporin/features/items/data/mock_catalog.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_query.dart';

class MockItemRepository implements ItemRepository {
  const MockItemRepository({
    this.latency = const Duration(milliseconds: 220),
  });

  final Duration latency;

  @override
  Future<List<Item>> fetchItems(ItemQuery query) async {
    await Future<void>.delayed(latency);

    final search = query.search.trim().toLowerCase();
    final results = mockItems.where((item) {
      if (query.type != null && item.type != query.type) {
        return false;
      }
      if (query.categoryId != null &&
          item.category.id != query.categoryId) {
        return false;
      }
      if (search.isNotEmpty) {
        final haystack =
            '${item.title} ${item.description} ${item.location} ${item.category.name}'
                .toLowerCase();
        if (!haystack.contains(search)) {
          return false;
        }
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return List.unmodifiable(results);
  }

  @override
  Future<Item?> fetchById(int id) async {
    await Future<void>.delayed(latency);

    for (final item in mockItems) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}

class MockCategoryRepository implements CategoryRepository {
  const MockCategoryRepository({
    this.latency = const Duration(milliseconds: 80),
  });

  final Duration latency;

  @override
  Future<List<Category>> fetchCategories() async {
    await Future<void>.delayed(latency);
    return mockCategories;
  }
}
