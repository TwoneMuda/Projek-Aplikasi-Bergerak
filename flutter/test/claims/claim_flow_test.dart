import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laporin/app/app.dart';
import 'package:laporin/core/media/image_picker_service.dart';
import 'package:laporin/core/media/media_providers.dart';
import 'package:laporin/core/media/picked_image.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/data/mock_auth_repository.dart';
import 'package:laporin/features/claims/data/claim_repository.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/domain/claim_exception.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/widgets/item_card.dart';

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

class _FailingClaimRepository implements ClaimRepository {
  @override
  Future<List<Claim>> fetchClaimsForItem(int itemId) async => const [];

  @override
  Future<List<Claim>> fetchMyClaims() async => const [];

  @override
  Future<Claim> submitClaim({
    required int itemId,
    required String message,
    Uint8List? evidenceBytes,
    String? evidenceName,
  }) async {
    throw const ClaimException('Klaim gagal dikirim');
  }

  @override
  Future<Claim> updateClaimStatus(int claimId, ClaimStatus status) async {
    throw const ClaimException('Klaim gagal diproses');
  }
}

class _FieldErrorClaimRepository implements ClaimRepository {
  @override
  Future<List<Claim>> fetchClaimsForItem(int itemId) async => const [];

  @override
  Future<List<Claim>> fetchMyClaims() async => const [];

  @override
  Future<Claim> submitClaim({
    required int itemId,
    required String message,
    Uint8List? evidenceBytes,
    String? evidenceName,
  }) async {
    throw const ClaimException(
      'Data yang dikirim tidak valid',
      fieldErrors: {
        'message': 'Pesan klaim tidak valid',
        'evidence': 'Foto bukti tidak valid (maks. 5 MB, JPG/PNG/WEBP)',
      },
    );
  }

  @override
  Future<Claim> updateClaimStatus(int claimId, ClaimStatus status) async {
    throw const ClaimException('Klaim gagal diproses');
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
    ClaimRepository? claimRepository,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(
            createAuthRepository(storage),
          ),
          ...mockCatalogOverrides(),
          ...mockClaimOverrides(claimRepository: claimRepository),
          if (picker != null)
            imagePickerServiceProvider.overrideWithValue(picker),
        ],
        child: const LaporinApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<MemoryStorage> signedInStorage({
    String email = 'budi@example.com',
  }) async {
    final storage = MemoryStorage();
    await createAuthRepository(storage)
        .login(email: email, password: 'password');
    return storage;
  }

  Future<void> openItem(WidgetTester tester, String title) async {
    await tester.enterText(find.byType(TextField), title);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ItemCard).first);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
  }

  Future<void> settleAsync(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> flushSnackBars(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('detail barang temuan menampilkan aksi klaim sesuai peran', (
    tester,
  ) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);

    await openItem(tester, 'Kunci motor dengan gantungan biru');
    expect(find.text('Klaim masuk'), findsOneWidget);
    expect(find.text('1 klaim menunggu keputusanmu.'), findsOneWidget);
    expect(find.text('Kelola klaim'), findsOneWidget);
    expect(find.text('Ajukan klaim'), findsNothing);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await openItem(tester, 'Botol minum stainless');
    expect(find.text('Klaim sedang ditinjau'), findsOneWidget);
    expect(find.text('Ajukan klaim'), findsNothing);

    await tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Lihat klaim saya'),
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Klaim saya'), findsOneWidget);
    expect(find.text('1 klaim'), findsOneWidget);
    expect(find.text('Botol minum stainless'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
  });

  testWidgets('pengguna lain melihat tombol untuk mengajukan klaim', (
    tester,
  ) async {
    final storage = await signedInStorage(email: 'dewi@example.com');
    await pumpApp(tester, storage: storage);

    await openItem(tester, 'Kunci motor dengan gantungan biru');

    expect(find.text('Barang ini milikmu?'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Ajukan klaim'), findsOneWidget);
    expect(find.text('Klaim masuk'), findsNothing);
  });

  testWidgets('mengajukan klaim dengan pesan dan bukti foto', (tester) async {
    final storage = await signedInStorage(email: 'dewi@example.com');
    final picker = _FakeImagePicker()
      ..next = PickedImage(bytes: _transparentPng, name: 'bukti.png');
    await pumpApp(tester, storage: storage, picker: picker);

    await openItem(tester, 'Kunci motor dengan gantungan biru');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Ajukan klaim'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Ajukan klaim'), findsOneWidget);
    expect(find.text('Kirim klaim'), findsOneWidget);
    expect(find.text('Klaim barang ini'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kirim klaim'));
    expect(find.text('Pesan klaim wajib diisi'), findsOneWidget);

    const message = 'Gantungan huruf B biru, ada dua kunci motor.';
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Pesan klaim'),
      message,
    );
    await tester.pumpAndSettle();

    final addPhoto = find.text('Tambah foto');
    await tester.ensureVisible(addPhoto);
    await tester.pumpAndSettle();
    await tester.tap(addPhoto);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeri').last);
    await tester.pumpAndSettle();

    expect(picker.lastSource, ImageSourceOption.gallery);
    expect(find.text('bukti.png'), findsOneWidget);
    expect(find.text('Ganti foto'), findsOneWidget);

    final submit = find.widgetWithText(FilledButton, 'Kirim klaim');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    await settleAsync(tester);

    expect(find.text('Klaim berhasil dikirim'), findsOneWidget);
    expect(find.text('Klaim sedang ditinjau'), findsOneWidget);
    expect(find.text('Lihat klaim saya'), findsOneWidget);

    await tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Lihat klaim saya'),
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Klaim saya'), findsOneWidget);
    expect(find.text('1 klaim'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Kunci motor dengan gantungan biru'), findsOneWidget);
    expect(find.text(message), findsOneWidget);

    await tester.tap(find.text(message));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Klaim sedang ditinjau'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, storage: storage);
    await openItem(tester, 'Kunci motor dengan gantungan biru');

    expect(find.text('Klaim sedang ditinjau'), findsOneWidget);
    await flushSnackBars(tester);
  });

  testWidgets('pelapor menyetujui klaim dan status barang menjadi diklaim', (
    tester,
  ) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);

    await openItem(tester, 'Kunci motor dengan gantungan biru');
    await tapVisible(tester, find.text('Kelola klaim'));
    await settleAsync(tester);

    expect(find.text('Klaim barang'), findsOneWidget);
    expect(find.text('2 klaim'), findsOneWidget);
    expect(find.text('Siti Rahayu'), findsOneWidget);
    expect(find.text('Andi Wijaya'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Setujui'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Tolak'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(FilledButton, 'Setujui'));
    expect(find.text('Setujui klaim ini?'), findsOneWidget);

    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Setujui'),
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await settleAsync(tester);

    expect(find.text('Klaim Siti Rahayu disetujui'), findsOneWidget);
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    expect(find.text('Menunggu'), findsNothing);
    expect(find.text('Setujui'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
    expect(
      find.textContaining('Barang sudah berstatus Diklaim'),
      findsOneWidget,
    );
    expect(find.text('Diklaim'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await settleAsync(tester);

    expect(find.text('Diklaim'), findsOneWidget);
    expect(find.text('Barang sudah diklaim.'), findsOneWidget);
    await flushSnackBars(tester);
  });

  testWidgets('pelapor menolak klaim tanpa mengubah status barang', (
    tester,
  ) async {
    final storage = await signedInStorage();
    await pumpApp(tester, storage: storage);

    await openItem(tester, 'Kunci motor dengan gantungan biru');
    await tapVisible(tester, find.text('Kelola klaim'));
    await settleAsync(tester);

    await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Tolak'));
    expect(find.text('Tolak klaim ini?'), findsOneWidget);

    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Tolak'),
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await settleAsync(tester);

    expect(find.text('Klaim Siti Rahayu ditolak'), findsOneWidget);
    expect(find.text('Menunggu'), findsNothing);
    expect(find.text('Ditolak'), findsNWidgets(2));
    expect(find.text('Semua klaim sudah diproses.'), findsOneWidget);
    expect(find.text('Terbuka'), findsOneWidget);
    expect(find.text('Setujui'), findsNothing);
    expect(find.text('Tolak'), findsNothing);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await settleAsync(tester);

    expect(find.text('Terbuka'), findsOneWidget);
    expect(find.text('2 klaim sudah diproses.'), findsOneWidget);
    await flushSnackBars(tester);
  });

  testWidgets('klaim saya kosong mengarahkan ke daftar barang temuan', (
    tester,
  ) async {
    final storage = await signedInStorage(email: 'dewi@example.com');
    await pumpApp(tester, storage: storage);

    expect(find.byTooltip('Klaim saya'), findsOneWidget);
    await tester.tap(find.byTooltip('Klaim saya'));
    await tester.pumpAndSettle();
    await settleAsync(tester);

    expect(find.text('Klaim saya'), findsOneWidget);
    expect(find.text('Belum ada klaim'), findsOneWidget);

    await tapVisible(tester, find.text('Lihat barang temuan'));

    final segmented = tester.widget<SegmentedButton<ItemType?>>(
      find.byType(SegmentedButton<ItemType?>),
    );
    expect(segmented.selected, {ItemType.found});
  });

  testWidgets('kegagalan mengirim klaim menampilkan pesan kesalahan', (
    tester,
  ) async {
    final storage = await signedInStorage(email: 'dewi@example.com');
    await pumpApp(
      tester,
      storage: storage,
      claimRepository: _FailingClaimRepository(),
    );

    await openItem(tester, 'Kunci motor dengan gantungan biru');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Ajukan klaim'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Pesan klaim'),
      'Gantungan huruf B biru.',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kirim klaim'));

    expect(find.text('Klaim gagal dikirim'), findsOneWidget);
    expect(find.text('Ajukan klaim'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Kirim klaim'), findsOneWidget);
  });

  testWidgets(
    'error validasi server klaim tampil di field terkait dan hilang saat diperbaiki',
    (tester) async {
      final storage = await signedInStorage(email: 'dewi@example.com');
      await pumpApp(
        tester,
        storage: storage,
        claimRepository: _FieldErrorClaimRepository(),
      );

      await openItem(tester, 'Kunci motor dengan gantungan biru');
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Ajukan klaim'),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Pesan klaim'),
        'Gantungan huruf B biru.',
      );
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Kirim klaim'),
      );

      expect(find.text('Pesan klaim tidak valid'), findsOneWidget);
      expect(
        find.text('Foto bukti tidak valid (maks. 5 MB, JPG/PNG/WEBP)'),
        findsOneWidget,
      );
      expect(find.text('Ajukan klaim'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Pesan klaim'),
        'Gantungan huruf B biru dengan dua kunci.',
      );
      await tester.pumpAndSettle();

      expect(find.text('Pesan klaim tidak valid'), findsNothing);
      expect(
        find.text('Foto bukti tidak valid (maks. 5 MB, JPG/PNG/WEBP)'),
        findsOneWidget,
      );
    },
  );
}
