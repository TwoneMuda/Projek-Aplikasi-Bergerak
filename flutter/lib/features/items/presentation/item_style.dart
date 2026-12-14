import 'package:flutter/material.dart';
import 'package:laporin/core/theme/app_colors.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';

extension ItemTypeStyle on ItemType {
  String get label => switch (this) {
        ItemType.lost => 'Hilang',
        ItemType.found => 'Temuan',
      };

  Color get color => switch (this) {
        ItemType.lost => AppColors.lost,
        ItemType.found => AppColors.found,
      };
}

extension ItemStatusStyle on ItemStatus {
  String get label => switch (this) {
        ItemStatus.open => 'Terbuka',
        ItemStatus.claimed => 'Diklaim',
        ItemStatus.returned => 'Sudah kembali',
      };

  Color get color => switch (this) {
        ItemStatus.open => const Color(0xFF15803D),
        ItemStatus.claimed => AppColors.lost,
        ItemStatus.returned => const Color(0xFF64748B),
      };
}

extension CategoryKindStyle on CategoryKind {
  IconData get icon => switch (this) {
        CategoryKind.electronics => Icons.devices_rounded,
        CategoryKind.bag => Icons.backpack_rounded,
        CategoryKind.key => Icons.key_rounded,
        CategoryKind.document => Icons.badge_rounded,
        CategoryKind.clothing => Icons.checkroom_rounded,
        CategoryKind.other => Icons.category_rounded,
      };
}
