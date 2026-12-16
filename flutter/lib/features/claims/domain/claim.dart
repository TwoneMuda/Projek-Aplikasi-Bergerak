import 'dart:typed_data';

import 'package:laporin/features/items/domain/item.dart';

enum ClaimStatus { pending, approved, rejected }

class Claim {
  const Claim({
    required this.id,
    required this.itemId,
    required this.userId,
    required this.userName,
    required this.message,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.item,
    this.evidenceBytes,
    this.evidenceUrl,
  });

  final int id;
  final int itemId;
  final int userId;
  final String userName;
  final String message;
  final ClaimStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Item? item;
  final Uint8List? evidenceBytes;
  final String? evidenceUrl;

  Claim copyWith({ClaimStatus? status, DateTime? updatedAt, Item? item}) {
    return Claim(
      id: id,
      itemId: itemId,
      userId: userId,
      userName: userName,
      message: message,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      item: item ?? this.item,
      evidenceBytes: evidenceBytes,
      evidenceUrl: evidenceUrl,
    );
  }
}
