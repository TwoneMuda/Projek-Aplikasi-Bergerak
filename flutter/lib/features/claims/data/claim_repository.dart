import 'dart:typed_data';

import 'package:laporin/features/claims/domain/claim.dart';

abstract interface class ClaimRepository {
  Future<List<Claim>> fetchMyClaims();

  Future<List<Claim>> fetchClaimsForItem(int itemId);

  Future<Claim> submitClaim({
    required int itemId,
    required String message,
    Uint8List? evidenceBytes,
    String? evidenceName,
  });

  Future<Claim> updateClaimStatus(int claimId, ClaimStatus status);
}
