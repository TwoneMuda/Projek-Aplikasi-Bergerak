import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';
import 'package:laporin/features/claims/data/mock_claim_repository.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/domain/claim_exception.dart';
import 'package:laporin/features/items/data/mock_item_repository.dart';
import 'package:laporin/features/items/domain/item.dart';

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
  const andi = AuthUser(
    id: 3,
    name: 'Andi Wijaya',
    email: 'andi@example.com',
    phone: '081234567803',
  );
  const dewi = AuthUser(
    id: 4,
    name: 'Dewi Lestari',
    email: 'dewi@example.com',
    phone: '081234567804',
  );

  MockItemRepository createItemRepository({MemoryStorage? storage}) {
    return MockItemRepository(latency: Duration.zero, storage: storage);
  }

  MockClaimRepository createClaimRepository({
    AuthUser? user,
    MemoryStorage? storage,
    MockItemRepository? itemRepository,
    List<Claim>? seedClaims,
    DateTime Function()? clock,
  }) {
    return MockClaimRepository(
      itemRepository: itemRepository ?? createItemRepository(storage: storage),
      latency: Duration.zero,
      currentUser: () => user,
      storage: storage,
      seedClaims: seedClaims,
      clock: clock,
    );
  }

  Matcher throwsClaimMessage(String message) {
    return throwsA(
      isA<ClaimException>().having(
        (error) => error.message,
        'message',
        message,
      ),
    );
  }

  test(
    'klaim baru tersimpan sebagai menunggu dan muncul di klaim saya',
    () async {
      final storage = MemoryStorage();
      final repository = createClaimRepository(user: dewi, storage: storage);

      final created = await repository.submitClaim(
        itemId: 2,
        message: '  Gantungan huruf B biru dengan dua kunci motor.  ',
        evidenceBytes: Uint8List.fromList([5, 4, 3]),
      );

      expect(created.id, 4);
      expect(created.status, ClaimStatus.pending);
      expect(created.userId, dewi.id);
      expect(created.userName, dewi.name);
      expect(created.message, 'Gantungan huruf B biru dengan dua kunci motor.');
      expect(created.evidenceBytes, [5, 4, 3]);
      expect(created.item?.title, 'Kunci motor dengan gantungan biru');

      final mine = await repository.fetchMyClaims();
      expect(mine.map((claim) => claim.id), [created.id]);

      final reloaded = createClaimRepository(user: dewi, storage: storage);
      final restored = await reloaded.fetchMyClaims();
      expect(restored, hasLength(1));
      expect(restored.single.message, created.message);
      expect(restored.single.evidenceBytes, [5, 4, 3]);
      expect(restored.single.item?.id, 2);
    },
  );

  test('klaim ditolak untuk barang hilang dan barang milik sendiri', () async {
    final repository = createClaimRepository(user: dewi);

    await expectLater(
      repository.submitClaim(itemId: 1, message: 'Dompet saya'),
      throwsClaimMessage('Klaim hanya untuk barang temuan'),
    );

    final ownerRepository = createClaimRepository(user: siti);
    await expectLater(
      ownerRepository.submitClaim(itemId: 4, message: 'Botol saya'),
      throwsClaimMessage('Kamu tidak bisa mengklaim barang milikmu sendiri'),
    );

    await expectLater(
      createClaimRepository(user: budi).submitClaim(itemId: 4, message: 'x'),
      throwsClaimMessage('Kamu sudah mengajukan klaim untuk barang ini'),
    );
  });

  test(
    'klaim ganda ditolak, tetapi bisa diajukan lagi setelah ditolak',
    () async {
      final storage = MemoryStorage();
      final itemRepository = createItemRepository(storage: storage);
      final dewiRepository = createClaimRepository(
        user: dewi,
        storage: storage,
        itemRepository: itemRepository,
      );

      final first = await dewiRepository.submitClaim(
        itemId: 2,
        message: 'Punya saya, ada gantungan B.',
      );
      await expectLater(
        dewiRepository.submitClaim(itemId: 2, message: 'Klaim kedua'),
        throwsClaimMessage('Kamu sudah mengajukan klaim untuk barang ini'),
      );

      final budiRepository = createClaimRepository(
        user: budi,
        storage: storage,
        itemRepository: itemRepository,
      );
      await budiRepository.updateClaimStatus(first.id, ClaimStatus.rejected);

      final dewiReloaded = createClaimRepository(
        user: dewi,
        storage: storage,
        itemRepository: itemRepository,
      );
      final second = await dewiReloaded.submitClaim(
        itemId: 2,
        message: 'Klaim ulang dengan ciri lebih lengkap.',
      );
      expect(second.id, greaterThan(first.id));
      expect(second.status, ClaimStatus.pending);

      final mine = await dewiReloaded.fetchMyClaims();
      expect(mine, hasLength(2));
      expect(mine.first.status, ClaimStatus.pending);
      expect(mine.last.status, ClaimStatus.rejected);
    },
  );

  test('pesan klaim dan sesi divalidasi', () async {
    final repository = createClaimRepository(user: dewi);

    await expectLater(
      repository.submitClaim(itemId: 2, message: '   '),
      throwsClaimMessage('Pesan klaim wajib diisi'),
    );
    await expectLater(
      repository.submitClaim(itemId: 2, message: 'a' * 1001),
      throwsClaimMessage('Pesan klaim maksimal 1000 karakter'),
    );

    final guest = createClaimRepository();
    expect(await guest.fetchMyClaims(), isEmpty);
    await expectLater(
      guest.submitClaim(itemId: 2, message: 'Tes'),
      throwsClaimMessage('Kamu harus masuk untuk mengelola klaim'),
    );
    await expectLater(
      guest.updateClaimStatus(1, ClaimStatus.approved),
      throwsClaimMessage('Kamu harus masuk untuk mengelola klaim'),
    );
  });

  test('hanya pelapor yang bisa melihat dan memproses klaim barang', () async {
    final repository = createClaimRepository(user: dewi);

    await expectLater(
      repository.fetchClaimsForItem(2),
      throwsClaimMessage('Kamu tidak berhak melihat klaim barang ini'),
    );
    await expectLater(
      repository.fetchClaimsForItem(4),
      throwsClaimMessage('Kamu tidak berhak melihat klaim barang ini'),
    );
    await expectLater(
      repository.updateClaimStatus(1, ClaimStatus.approved),
      throwsClaimMessage('Hanya pelapor barang yang bisa mengelola klaim'),
    );
    await expectLater(
      repository.fetchClaimsForItem(999),
      throwsClaimMessage('Barang tidak ditemukan'),
    );
    await expectLater(
      repository.updateClaimStatus(999, ClaimStatus.approved),
      throwsClaimMessage('Klaim tidak ditemukan'),
    );
    await expectLater(
      repository.submitClaim(itemId: 999, message: 'Tes'),
      throwsClaimMessage('Barang tidak ditemukan'),
    );
  });

  test(
    'menyetujui klaim mengubah status barang dan menolak klaim lain',
    () async {
      final storage = MemoryStorage();
      final itemRepository = createItemRepository(storage: storage);
      final dewiRepository = createClaimRepository(
        user: dewi,
        storage: storage,
        itemRepository: itemRepository,
      );
      final budiRepository = createClaimRepository(
        user: budi,
        storage: storage,
        itemRepository: itemRepository,
        clock: () => DateTime(2026, 12, 15, 10),
      );

      final dewiClaim = await dewiRepository.submitClaim(
        itemId: 2,
        message: 'Gantungan B biru.',
      );

      final resolved = await budiRepository.updateClaimStatus(
        1,
        ClaimStatus.approved,
      );
      expect(resolved.status, ClaimStatus.approved);
      expect(resolved.item?.status, ItemStatus.claimed);

      final claims = await budiRepository.fetchClaimsForItem(2);
      final byId = {for (final claim in claims) claim.id: claim};
      expect(byId[1]?.status, ClaimStatus.approved);
      expect(byId[1]?.updatedAt, DateTime(2026, 12, 15, 10));
      expect(byId[2]?.status, ClaimStatus.rejected);
      expect(byId[dewiClaim.id]?.status, ClaimStatus.rejected);

      final item = await itemRepository.fetchById(2);
      expect(item?.status, ItemStatus.claimed);

      await expectLater(
        budiRepository.submitClaim(itemId: 2, message: 'Klaim baru'),
        throwsClaimMessage('Kamu tidak bisa mengklaim barang milikmu sendiri'),
      );
      await expectLater(
        dewiRepository.submitClaim(itemId: 2, message: 'Klaim baru'),
        throwsClaimMessage('Barang sudah tidak bisa diklaim'),
      );
      await expectLater(
        budiRepository.updateClaimStatus(1, ClaimStatus.rejected),
        throwsClaimMessage('Klaim sudah diproses'),
      );
      await expectLater(
        budiRepository.updateClaimStatus(2, ClaimStatus.approved),
        throwsClaimMessage('Klaim sudah diproses'),
      );
      await expectLater(
        budiRepository.updateClaimStatus(dewiClaim.id, ClaimStatus.pending),
        throwsClaimMessage('Status klaim tidak valid'),
      );

      final reloadedItems = createItemRepository(storage: storage);
      expect((await reloadedItems.fetchById(2))?.status, ItemStatus.claimed);

      final reloadedClaims = createClaimRepository(
        user: budi,
        storage: storage,
        itemRepository: reloadedItems,
      );
      final restored = await reloadedClaims.fetchClaimsForItem(2);
      expect(
        {for (final claim in restored) claim.id: claim.status},
        {
          1: ClaimStatus.approved,
          2: ClaimStatus.rejected,
          dewiClaim.id: ClaimStatus.rejected,
        },
      );
    },
  );

  test('menolak klaim mempertahankan status barang terbuka', () async {
    final storage = MemoryStorage();
    final itemRepository = createItemRepository(storage: storage);
    final budiRepository = createClaimRepository(
      user: budi,
      storage: storage,
      itemRepository: itemRepository,
    );
    final dewiRepository = createClaimRepository(
      user: dewi,
      storage: storage,
      itemRepository: itemRepository,
    );
    final dewiClaim = await dewiRepository.submitClaim(
      itemId: 2,
      message: 'Gantungan B biru.',
    );

    final resolved = await budiRepository.updateClaimStatus(
      1,
      ClaimStatus.rejected,
    );
    expect(resolved.status, ClaimStatus.rejected);

    final item = await itemRepository.fetchById(2);
    expect(item?.status, ItemStatus.open);

    final claims = await budiRepository.fetchClaimsForItem(2);
    final byId = {for (final claim in claims) claim.id: claim};
    expect(byId[1]?.status, ClaimStatus.rejected);
    expect(byId[dewiClaim.id]?.status, ClaimStatus.pending);

    final approved = await budiRepository.updateClaimStatus(
      dewiClaim.id,
      ClaimStatus.approved,
    );
    expect(approved.status, ClaimStatus.approved);
    expect(approved.item?.status, ItemStatus.claimed);
  });

  test(
    'klaim milik pengguna yang masuk hanya memuat klaimnya sendiri',
    () async {
      final budiClaims = await createClaimRepository(user: budi)
          .fetchMyClaims();
      expect(budiClaims.map((claim) => claim.itemId), [4]);
      expect(budiClaims.single.status, ClaimStatus.pending);

      final sitiClaims = await createClaimRepository(user: siti)
          .fetchMyClaims();
      expect(sitiClaims.map((claim) => claim.itemId), [2]);

      final andiClaims = await createClaimRepository(user: andi)
          .fetchMyClaims();
      expect(andiClaims.map((claim) => claim.itemId), [2]);
      expect(andiClaims.single.status, ClaimStatus.rejected);

      final dewiClaims = await createClaimRepository(user: dewi)
          .fetchMyClaims();
      expect(dewiClaims, isEmpty);
    },
  );
}
