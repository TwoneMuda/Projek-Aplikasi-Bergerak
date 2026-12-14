import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/features/items/data/mock_item_repository.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_query.dart';

void main() {
  const repository = MockItemRepository(latency: Duration.zero);

  test('mengembalikan semua barang tanpa filter', () async {
    final items = await repository.fetchItems(const ItemQuery());
    expect(items, isNotEmpty);
  });

  test('memfilter barang berdasarkan tipe', () async {
    final items = await repository.fetchItems(
      const ItemQuery(type: ItemType.lost),
    );

    expect(items, isNotEmpty);
    expect(items.every((item) => item.type == ItemType.lost), isTrue);
  });

  test('memfilter barang berdasarkan kategori', () async {
    final items = await repository.fetchItems(
      const ItemQuery(categoryId: 1),
    );

    expect(items, isNotEmpty);
    expect(items.every((item) => item.category.id == 1), isTrue);
  });

  test('pencarian mencakup lokasi dan kategori', () async {
    final byLocation = await repository.fetchItems(
      const ItemQuery(search: 'perpustakaan'),
    );
    final byCategory = await repository.fetchItems(
      const ItemQuery(search: 'elektronik'),
    );

    expect(byLocation, isNotEmpty);
    expect(
      byLocation.every(
        (item) => item.location.toLowerCase().contains('perpustakaan'),
      ),
      isTrue,
    );
    expect(byCategory, isNotEmpty);
    expect(
      byCategory.every((item) => item.category.name == 'Elektronik'),
      isTrue,
    );
  });

  test('barang diurutkan dari yang terbaru', () async {
    final items = await repository.fetchItems(const ItemQuery());

    for (var index = 1; index < items.length; index++) {
      expect(
        items[index - 1].createdAt.isBefore(items[index].createdAt),
        isFalse,
      );
    }
  });

  test('detail barang mengembalikan null jika tidak ada', () async {
    expect(await repository.fetchById(1), isNotNull);
    expect(await repository.fetchById(999), isNull);
  });
}
