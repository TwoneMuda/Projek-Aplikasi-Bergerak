import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laporin/app/app.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/items/data/item_repository.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_exception.dart';
import 'package:laporin/features/items/domain/item_query.dart';
import 'package:laporin/features/items/presentation/widgets/item_card.dart';

import 'helpers/auth_test_helpers.dart';

class _RetryItemRepository implements ItemRepository {
  bool fail = true;
  int fetchCalls = 0;

  @override
  Future<List<Item>> fetchItems(ItemQuery query) async {
    fetchCalls++;
    if (fail) {
      throw const ItemException('Server sedang sibuk');
    }
    return const [];
  }

  @override
  Future<Item?> fetchById(int id) async => null;

  @override
  Future<List<Item>> fetchMyItems() async => const [];

  @override
  Future<Item> createItem(ItemDraft draft) async {
    throw UnimplementedError();
  }

  @override
  Future<Item> updateItemStatus(int id, ItemStatus status) async {
    throw UnimplementedError();
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  Widget buildApp({ItemRepository? itemRepository}) {
    return ProviderScope(
      overrides: [
        storageProvider.overrideWithValue(MemoryStorage()),
        authRepositoryProvider.overrideWithValue(
          const SignedInAuthRepository(),
        ),
        ...mockCatalogOverrides(itemRepository: itemRepository),
        ...mockClaimOverrides(),
      ],
      child: const LaporinApp(),
    );
  }

  testWidgets('beranda menampilkan pesan error dan tombol coba lagi', (
    tester,
  ) async {
    final repository = _RetryItemRepository();
    await tester.pumpWidget(buildApp(itemRepository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat laporan'), findsOneWidget);
    expect(find.text('Server sedang sibuk'), findsOneWidget);

    repository.fail = false;
    final callsBeforeRetry = repository.fetchCalls;
    await tester.tap(find.widgetWithText(FilledButton, 'Coba lagi'));
    await tester.pumpAndSettle();

    expect(repository.fetchCalls, greaterThan(callsBeforeRetry));
    expect(find.text('Gagal memuat laporan'), findsNothing);
    expect(find.text('Belum ada laporan'), findsOneWidget);
  });

  testWidgets('beranda menampilkan daftar laporan', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Laporan terbaru'), findsOneWidget);
    expect(find.byType(ItemCard), findsWidgets);
  });

  testWidgets('pencarian tanpa hasil menampilkan empty state', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'tidak ada barang ini');
    await tester.pumpAndSettle();

    expect(find.text('Barang tidak ditemukan'), findsOneWidget);
    expect(find.text('Reset filter'), findsOneWidget);
  });

  testWidgets('membuka detail barang', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ItemCard).first);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Deskripsi'), findsOneWidget);
    expect(find.text('Dilaporkan oleh'), findsOneWidget);
  });
}
