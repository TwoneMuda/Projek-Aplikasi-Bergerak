import 'dart:typed_data';

import 'package:laporin/features/items/domain/item.dart';

class ItemDraft {
  const ItemDraft({
    required this.type,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.location,
    required this.date,
    this.imageBytes,
    this.imageName,
  });

  final ItemType type;
  final int categoryId;
  final String title;
  final String description;
  final String location;
  final DateTime date;
  final Uint8List? imageBytes;
  final String? imageName;
}
