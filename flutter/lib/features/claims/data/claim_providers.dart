import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/core/api/api_providers.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/claims/data/api_claim_repository.dart';
import 'package:laporin/features/claims/data/claim_repository.dart';
import 'package:laporin/features/claims/domain/claim.dart';

final claimRepositoryProvider = Provider<ClaimRepository>((ref) {
  return ApiClaimRepository(client: ref.watch(apiClientProvider));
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
