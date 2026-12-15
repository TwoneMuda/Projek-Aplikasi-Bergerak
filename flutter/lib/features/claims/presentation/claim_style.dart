import 'package:flutter/material.dart';
import 'package:laporin/features/claims/domain/claim.dart';

extension ClaimStatusStyle on ClaimStatus {
  String get label => switch (this) {
    ClaimStatus.pending => 'Menunggu',
    ClaimStatus.approved => 'Disetujui',
    ClaimStatus.rejected => 'Ditolak',
  };

  Color get color => switch (this) {
    ClaimStatus.pending => const Color(0xFFB45309),
    ClaimStatus.approved => const Color(0xFF15803D),
    ClaimStatus.rejected => const Color(0xFFB91C1C),
  };

  IconData get icon => switch (this) {
    ClaimStatus.pending => Icons.hourglass_top_rounded,
    ClaimStatus.approved => Icons.check_circle_rounded,
    ClaimStatus.rejected => Icons.cancel_rounded,
  };
}
