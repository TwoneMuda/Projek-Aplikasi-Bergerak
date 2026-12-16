import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/core/api/api_providers.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/items/data/api_item_repository.dart';
import 'package:laporin/features/items/data/item_repository.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_query.dart';

final itemRepositoryProvider = Provider<ItemRepository>((ref) {
  return ApiItemRepository(client: ref.watch(apiClientProvider));
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return ApiCategoryRepository(client: ref.watch(apiClientProvider));
});

final categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).fetchCategories(),
);

class ItemQueryController extends Notifier<ItemQuery> {
  @override
  ItemQuery build() => const ItemQuery();

  void setType(ItemType? type) {
    state = ItemQuery(
      type: type,
      categoryId: state.categoryId,
      search: state.search,
    );
  }

  void setCategory(int? categoryId) {
    state = ItemQuery(
      type: state.type,
      categoryId: categoryId,
      search: state.search,
    );
  }

  void setSearch(String search) {
    state = ItemQuery(
      type: state.type,
      categoryId: state.categoryId,
      search: search,
    );
  }

  void reset() {
    state = const ItemQuery();
  }
}

final itemQueryProvider = NotifierProvider<ItemQueryController, ItemQuery>(
  ItemQueryController.new,
);

final itemsProvider = FutureProvider<List<Item>>((ref) {
  final query = ref.watch(itemQueryProvider);
  return ref.watch(itemRepositoryProvider).fetchItems(query);
});

final itemProvider = FutureProvider.family<Item?, int>((ref, id) {
  return ref.watch(itemRepositoryProvider).fetchById(id);
});

final myItemsProvider = FutureProvider<List<Item>>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(itemRepositoryProvider).fetchMyItems();
});
