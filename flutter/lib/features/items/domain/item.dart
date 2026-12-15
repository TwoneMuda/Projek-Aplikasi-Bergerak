import 'dart:typed_data';

import 'package:laporin/features/items/domain/category.dart';

enum ItemType { lost, found }

enum ItemStatus { open, claimed, returned }

class Item {
  const Item({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.date,
    required this.createdAt,
    required this.status,
    required this.category,
    required this.reporterId,
    required this.reporterName,
    this.imageUrl,
    this.imageBytes,
  });

  final int id;
  final ItemType type;
  final String title;
  final String description;
  final String location;
  final DateTime date;
  final DateTime createdAt;
  final ItemStatus status;
  final Category category;
  final int reporterId;
  final String reporterName;
  final String? imageUrl;
  final Uint8List? imageBytes;

  Item copyWith({ItemStatus? status}) {
    return Item(
      id: id,
      type: type,
      title: title,
      description: description,
      location: location,
      date: date,
      createdAt: createdAt,
      status: status ?? this.status,
      category: category,
      reporterId: reporterId,
      reporterName: reporterName,
      imageUrl: imageUrl,
      imageBytes: imageBytes,
    );
  }
}
