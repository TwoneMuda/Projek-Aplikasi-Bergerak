import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';
import 'package:laporin/features/items/data/mock_item_repository.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_exception.dart';
import 'package:laporin/features/items/domain/item_query.dart';

import '../helpers/auth_test_helpers.dart';

void main() {
  const budi = AuthUser(
    id: 1,
    name: 'Budi Santoso',
    email: 'budi@example.com',
    phone: '081234567801',
  );
  const siti = AuthUser(
    id: 2,
    name: 'Siti Rahayu',
    email: 'siti@example.com',
    phone: '081234567802',
  );

  ItemDraft draft({
    String title = 'Kalkulator scientific',
    ItemType type = ItemType.lost,
    int categoryId = 1,
    Uint8List? imageBytes,
    String? imageName,
  }) {
    return ItemDraft(
      type: type,
      categoryId: categoryId,
      title: title,
      description: 'Tertinggal di meja perpustakaan lantai dua.',
      location: 'Perpustakaan lantai 2',
      date: DateTime(2026, 12, 14),
      imageBytes: imageBytes,
      imageName: imageName,
    );
  }

  MockItemRepository createRepository({
    AuthUser? user,
    MemoryStorage? storage,
  }) {
    return MockItemRepository(
      latency: Duration.zero,
      currentUser: () => user,
      storage: storage,
    );
  }

  test('membuat laporan memakai akun yang sedang masuk', () async {
    final repository = createRepository(user: budi);

    final item = await repository.createItem(
      draft(
        type: ItemType.found,
        categoryId: 2,
        imageBytes: Uint8List.fromList([1, 2, 3]),
        imageName: 'dompet.jpg',
      ),
    );

    expect(item.id, greaterThan(12));
    expect(item.type, ItemType.found);
    expect(item.title, 'Kalkulator scientific');
    expect(item.category.name, 'Dompet & Tas');
    expect(item.status, ItemStatus.open);
    expect(item.reporterId, budi.id);
    expect(item.reporterName, budi.name);
    expect(item.imageBytes, [1, 2, 3]);
    expect(item.date, DateTime(2026, 12, 14));
  });

  test('laporan baru muncul di beranda dan laporan saya', () async {
    final repository = createRepository(user: budi);
    final created = await repository.createItem(draft());

    final all = await repository.fetchItems(const ItemQuery());
    expect(all.any((item) => item.id == created.id), isTrue);

    final mine = await repository.fetchMyItems();
    expect(mine.map((item) => item.id), [created.id]);

    final detail = await repository.fetchById(created.id);
    expect(detail?.title, created.title);
  });

  test('laporan saya hanya memuat milik pengguna yang masuk', () async {
    final storage = MemoryStorage();
    final budiRepository = createRepository(user: budi, storage: storage);
    final sitiRepository = createRepository(user: siti, storage: storage);

    final budiItem = await budiRepository.createItem(draft(title: 'Budi'));
    final sitiItem = await sitiRepository.createItem(draft(title: 'Siti'));

    final sitiItems = await sitiRepository.fetchMyItems();
    expect(sitiItems.map((item) => item.id), [sitiItem.id]);
    expect(sitiItems.any((item) => item.id == budiItem.id), isFalse);
  });

  test('membuat laporan tanpa sesi ditolak', () async {
    final repository = createRepository();

    await expectLater(
      repository.createItem(draft()),
      throwsA(
        isA<ItemException>().having(
          (error) => error.message,
          'message',
          'Kamu harus masuk untuk membuat laporan',
        ),
      ),
    );
    expect(await repository.fetchMyItems(), isEmpty);
  });

  test('kategori yang tidak dikenal ditolak', () async {
    final repository = createRepository(user: budi);

    await expectLater(
      repository.createItem(draft(categoryId: 99)),
      throwsA(
        isA<ItemException>().having(
          (error) => error.message,
          'message',
          'Kategori tidak ditemukan',
        ),
      ),
    );
  });

  test(
    'laporan dan fotonya tetap ada setelah repository dibuat ulang',
    () async {
      final storage = MemoryStorage();
      final image = Uint8List.fromList([9, 8, 7, 6]);
      final first = createRepository(user: budi, storage: storage);
      final created = await first.createItem(
        draft(
          title: 'Dompet cokelat',
          categoryId: 2,
          imageBytes: image,
          imageName: 'dompet.jpg',
        ),
      );

      final second = createRepository(user: budi, storage: storage);
      final loaded = await second.fetchById(created.id);

      expect(loaded, isNotNull);
      expect(loaded!.title, 'Dompet cokelat');
      expect(loaded.type, ItemType.lost);
      expect(loaded.category.id, 2);
      expect(loaded.reporterId, budi.id);
      expect(loaded.reporterName, budi.name);
      expect(loaded.imageBytes, image);
      expect(loaded.date, DateTime(2026, 12, 14));
      expect(loaded.createdAt, created.createdAt);

      final next = await second.createItem(draft(title: 'Payung lipat'));
      expect(next.id, created.id + 1);
    },
  );

  test(
    'data tersimpan yang rusak diabaikan tanpa menggagalkan muat data',
    () async {
      final storage = MemoryStorage();
      await storage.write('laporin.items.custom', '{bukan json');

      final repository = createRepository(user: budi, storage: storage);
      final items = await repository.fetchItems(const ItemQuery());

      expect(items, isNotEmpty);
      expect(await repository.fetchMyItems(), isEmpty);
    },
  );
}
