import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laporin/app/app.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/data/mock_auth_repository.dart';
import 'package:laporin/features/items/data/item_repository.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_exception.dart';
import 'package:laporin/features/items/domain/item_query.dart';
import 'package:laporin/core/media/image_picker_service.dart';
import 'package:laporin/core/media/media_providers.dart';
import 'package:laporin/core/media/picked_image.dart';

import '../helpers/auth_test_helpers.dart';

final _transparentPng = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _FakeImagePicker implements ImagePickerService {
  PickedImage? next;
  ImageSourceOption? lastSource;

  @override
  Future<PickedImage?> pickImage(ImageSourceOption source) async {
    lastSource = source;
    return next;
  }
}

class _FailingItemRepository implements ItemRepository {
  @override
  Future<Item> createItem(ItemDraft draft) async {
    throw const ItemException('Laporan gagal disimpan');
  }

  @override
  Future<Item?> fetchById(int id) async => null;

  @override
  Future<List<Item>> fetchItems(ItemQuery query) async => const [];

  @override
  Future<List<Item>> fetchMyItems() async => const [];

  @override
  Future<Item> updateItemStatus(int id, ItemStatus status) async {
    throw const ItemException('Laporan gagal disimpan');
  }
}

class _FieldErrorItemRepository implements ItemRepository {
  @override
  Future<Item> createItem(ItemDraft draft) async {
    throw const ItemException(
      'Data yang dikirim tidak valid',
      fieldErrors: {
        'type': 'Jenis laporan tidak valid',
        'categoryId': 'Kategori tidak ditemukan',
        'title': 'Judul laporan tidak valid',
        'location': 'Lokasi tidak valid',
        'date': 'Tanggal tidak valid',
        'description': 'Deskripsi tidak valid',
        'image': 'Foto barang tidak valid (maks. 5 MB, JPG/PNG/WEBP)',
      },
    );
  }

  @override
  Future<Item?> fetchById(int id) async => null;

  @override
  Future<List<Item>> fetchItems(ItemQuery query) async => const [];

  @override
  Future<List<Item>> fetchMyItems() async => const [];

  @override
  Future<Item> updateItemStatus(int id, ItemStatus status) async {
    throw const ItemException('Laporan gagal disimpan');
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  MockAuthRepository createAuthRepository(MemoryStorage storage) {
    return MockAuthRepository(
      storage: storage,
      latency: Duration.zero,
      restoreLatency: Duration.zero,
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required MemoryStorage storage,
    ImagePickerService? picker,
    ItemRepository? itemRepository,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(
            createAuthRepository(storage),
          ),
          ...mockCatalogOverrides(itemRepository: itemRepository),
          ...mockClaimOverrides(),
          if (picker != null)
            imagePickerServiceProvider.overrideWithValue(picker),
        ],
        child: const LaporinApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<MemoryStorage> signedInStorage({
    String email = 'dewi@example.com',
  }) async {
    final storage = MemoryStorage();
    await createAuthRepository(storage)
        .login(email: email, password: 'password');
    return storage;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> enterText(
    WidgetTester tester,
    Finder field,
    String value,
  ) async {
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, value);
  }

  Future<void> openReportForm(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Lapor'));
    await tester.pumpAndSettle();
    expect(find.text('Lapor barang'), findsOneWidget);
  }

  Future<void> fillReportForm(
    WidgetTester tester, {
    required String title,
    String typeLabel = 'Barang hilang',
    String dateLabel = 'Tanggal hilang',
    String locationLabel = 'Lokasi terakhir terlihat',
    String category = 'Elektronik',
    String location = 'Perpustakaan lantai 2',
    String description = 'Tertinggal di meja baca dekat jendela.',
  }) async {
    await tapText(tester, typeLabel);

    await enterText(
      tester,
      find.widgetWithText(TextFormField, 'Judul laporan'),
      title,
    );

    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(category).last);
    await tester.pumpAndSettle();

    await enterText(
      tester,
      find.widgetWithText(TextFormField, locationLabel),
      location,
    );

    await tester.ensureVisible(find.widgetWithText(TextFormField, dateLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextFormField, dateLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih').last);
    await tester.pumpAndSettle();

    await enterText(
      tester,
      find.widgetWithText(TextFormField, 'Deskripsi'),
      description,
    );
  }

  testWidgets('form lapor menampilkan validasi saat field belum diisi', (
    tester,
  ) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);

    await openReportForm(tester);
    await tapText(tester, 'Kirim laporan');

    expect(find.text('Jenis laporan wajib dipilih'), findsOneWidget);
    expect(find.text('Judul wajib diisi'), findsOneWidget);
    expect(find.text('Kategori wajib dipilih'), findsOneWidget);
    expect(find.text('Lokasi wajib diisi'), findsOneWidget);
    expect(find.text('Tanggal wajib diisi'), findsOneWidget);
    expect(find.text('Deskripsi wajib diisi'), findsOneWidget);
    expect(find.text('Lapor barang'), findsOneWidget);
  });

  testWidgets(
    'mengirim laporan berfoto lalu tampil di beranda dan laporan saya',
    (tester) async {
      final storage = await signedInStorage();
      final picker = _FakeImagePicker()
        ..next = PickedImage(bytes: _transparentPng, name: 'kalkulator.png');
      await pumpApp(tester, storage: storage, picker: picker);

      expect(find.byTooltip('Laporan saya'), findsOneWidget);
      await openReportForm(tester);
      await fillReportForm(tester, title: 'Kalkulator scientific');

      await tester.ensureVisible(find.text('Tambah foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah foto'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Galeri');

      expect(picker.lastSource, ImageSourceOption.gallery);
      expect(find.text('Ganti foto'), findsOneWidget);
      expect(find.text('kalkulator.png'), findsOneWidget);

      await tapText(tester, 'Kirim laporan');

      expect(find.text('Laporan berhasil dibuat'), findsOneWidget);
      expect(find.text('Kalkulator scientific'), findsOneWidget);
      expect(find.text('Terbuka'), findsOneWidget);
      expect(find.text('Deskripsi'), findsOneWidget);
      expect(find.byType(Image), findsWidgets);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      expect(find.text('Laporan terbaru'), findsOneWidget);
      expect(find.text('Kalkulator scientific'), findsOneWidget);

      await tester.tap(find.byTooltip('Laporan saya'));
      await tester.pumpAndSettle();

      expect(find.text('Laporan saya'), findsOneWidget);
      expect(find.text('1 laporan'), findsOneWidget);
      expect(find.text('Kalkulator scientific'), findsOneWidget);
      expect(find.text('Terbuka'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, storage: storage);

      expect(find.text('Laporan terbaru'), findsOneWidget);
      expect(find.text('Kalkulator scientific'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('memilih foto menolak format salah dan bisa diabaikan', (
    tester,
  ) async {
    final storage = await signedInStorage();
    final picker = _FakeImagePicker();
    await pumpApp(tester, storage: storage, picker: picker);
    await openReportForm(tester);

    picker.next = PickedImage(bytes: _transparentPng, name: 'foto.jpg');
    await tester.ensureVisible(find.text('Tambah foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah foto'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Galeri');

    expect(picker.lastSource, ImageSourceOption.gallery);
    expect(find.text('foto.jpg'), findsOneWidget);
    expect(find.text('Ganti foto'), findsOneWidget);

    picker.next = PickedImage(bytes: _transparentPng, name: 'dokumen.pdf');
    await tapText(tester, 'Ganti foto');
    await tapText(tester, 'Kamera');

    expect(picker.lastSource, ImageSourceOption.camera);
    expect(find.text('Format foto harus JPG, PNG, atau WEBP'), findsOneWidget);
    expect(find.text('Tambah foto'), findsOneWidget);
    expect(find.text('Ganti foto'), findsNothing);

    await tapText(tester, 'Abaikan');

    expect(find.text('Format foto harus JPG, PNG, atau WEBP'), findsNothing);
    expect(find.text('Tambah foto'), findsOneWidget);
  });

  testWidgets('laporan saya kosong mengarahkan ke form lapor', (tester) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);

    await tester.tap(find.byTooltip('Laporan saya'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada laporan'), findsOneWidget);
    await tapText(tester, 'Buat laporan');

    expect(find.text('Lapor barang'), findsOneWidget);
  });

  testWidgets('kegagalan mengirim laporan menampilkan pesan kesalahan', (
    tester,
  ) async {
    final storage = await signedInStorage();
    await pumpApp(
      tester,
      storage: storage,
      itemRepository: _FailingItemRepository(),
    );

    await openReportForm(tester);
    await fillReportForm(tester, title: 'Payung lipat');
    await tapText(tester, 'Kirim laporan');

    expect(find.text('Laporan gagal disimpan'), findsOneWidget);
    expect(find.text('Lapor barang'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Kirim laporan'), findsOneWidget);
  });

  testWidgets(
    'error validasi server laporan tampil di field terkait dan hilang saat diperbaiki',
    (tester) async {
      final storage = await signedInStorage();
      await pumpApp(
        tester,
        storage: storage,
        itemRepository: _FieldErrorItemRepository(),
      );

      await openReportForm(tester);
      await fillReportForm(tester, title: 'Payung lipat');
      await tapText(tester, 'Kirim laporan');

      expect(find.text('Judul laporan tidak valid'), findsOneWidget);
      expect(find.text('Kategori tidak ditemukan'), findsOneWidget);
      expect(find.text('Lokasi tidak valid'), findsOneWidget);
      expect(find.text('Tanggal tidak valid'), findsOneWidget);
      expect(find.text('Deskripsi tidak valid'), findsOneWidget);
      expect(
        find.text('Foto barang tidak valid (maks. 5 MB, JPG/PNG/WEBP)'),
        findsOneWidget,
      );
      expect(find.text('Lapor barang'), findsOneWidget);

      await enterText(
        tester,
        find.widgetWithText(TextFormField, 'Judul laporan'),
        'Payung lipat biru',
      );
      await tester.pumpAndSettle();

      expect(find.text('Judul laporan tidak valid'), findsNothing);
      expect(find.text('Kategori tidak ditemukan'), findsOneWidget);
      expect(find.text('Lokasi tidak valid'), findsOneWidget);
      expect(find.text('Tanggal tidak valid'), findsOneWidget);
      expect(find.text('Deskripsi tidak valid'), findsOneWidget);
      expect(
        find.text('Foto barang tidak valid (maks. 5 MB, JPG/PNG/WEBP)'),
        findsOneWidget,
      );
    },
  );
}
