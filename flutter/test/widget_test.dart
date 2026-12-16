import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laporin/app/app.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/items/presentation/widgets/item_card.dart';

import 'helpers/auth_test_helpers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        storageProvider.overrideWithValue(MemoryStorage()),
        authRepositoryProvider.overrideWithValue(
          const SignedInAuthRepository(),
        ),
        ...mockCatalogOverrides(),
        ...mockClaimOverrides(),
      ],
      child: const LaporinApp(),
    );
  }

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
