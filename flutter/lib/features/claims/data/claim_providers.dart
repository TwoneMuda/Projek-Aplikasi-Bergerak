import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/claims/data/claim_repository.dart';
import 'package:laporin/features/claims/data/mock_claim_repository.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/items/data/providers.dart';

final claimRepositoryProvider = Provider<ClaimRepository>((ref) {
  return MockClaimRepository(
    itemRepository: ref.watch(itemRepositoryProvider),
    currentUser: () => ref.read(currentUserProvider),
    storage: ref.watch(storageProvider),
  );
});

final myClaimsProvider = FutureProvider<List<Claim>>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(claimRepositoryProvider).fetchMyClaims();
});

final itemClaimsProvider = FutureProvider.family<List<Claim>, int>((
  ref,
  itemId,
) {
  ref.watch(currentUserProvider);
  return ref.watch(claimRepositoryProvider).fetchClaimsForItem(itemId);
});
