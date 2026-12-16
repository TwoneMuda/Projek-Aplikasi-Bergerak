import 'dart:convert';
import 'dart:typed_data';

import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';
import 'package:laporin/features/claims/data/claim_repository.dart';
import 'package:laporin/features/claims/data/mock_claims.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/domain/claim_exception.dart';
import 'package:laporin/features/items/data/item_repository.dart';
import 'package:laporin/features/items/domain/item.dart';

class MockClaimRepository implements ClaimRepository {
  MockClaimRepository({
    required this.itemRepository,
    this.latency = const Duration(milliseconds: 220),
    this.currentUser,
    this.storage,
    this.storageKey = 'laporin.claims',
    DateTime Function()? clock,
    List<Claim>? seedClaims,
  }) : _now = clock ?? DateTime.now,
       _seedClaims = seedClaims ?? buildSeedClaims() {
    _claims.addAll(_seedClaims);
  }

  final ItemRepository itemRepository;
  final Duration latency;
  final AuthUser? Function()? currentUser;
  final KeyValueStorage? storage;
  final String storageKey;
  final DateTime Function() _now;
  final List<Claim> _seedClaims;
  final List<Claim> _claims = [];
  bool _loaded = false;

  @override
  Future<List<Claim>> fetchMyClaims() async {
    await _wait(latency);
    await _ensureLoaded();

    final user = currentUser?.call();
    if (user == null) {
      return const [];
    }

    final mine = _claims.where((claim) => claim.userId == user.id).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(await _withItems(mine));
  }

  @override
  Future<List<Claim>> fetchClaimsForItem(int itemId) async {
    await _wait(latency);
    await _ensureLoaded();

    final user = _requireUser();
    final item = await itemRepository.fetchById(itemId);
    if (item == null) {
      throw const ClaimException('Barang tidak ditemukan');
    }
    if (item.reporterId != user.id) {
      throw const ClaimException('Kamu tidak berhak melihat klaim barang ini');
    }

    final claims = _claims.where((claim) => claim.itemId == itemId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable([
      for (final claim in claims) claim.copyWith(item: item),
    ]);
  }

  @override
  Future<Claim> submitClaim({
    required int itemId,
    required String message,
    Uint8List? evidenceBytes,
    String? evidenceName,
  }) async {
    await _wait(latency);
    await _ensureLoaded();

    final user = _requireUser();
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      throw const ClaimException('Pesan klaim wajib diisi');
    }
    if (trimmed.length > 1000) {
      throw const ClaimException('Pesan klaim maksimal 1000 karakter');
    }

    final item = await itemRepository.fetchById(itemId);
    if (item == null) {
      throw const ClaimException('Barang tidak ditemukan');
    }
    if (item.type != ItemType.found) {
      throw const ClaimException('Klaim hanya untuk barang temuan');
    }
    if (item.reporterId == user.id) {
      throw const ClaimException(
        'Kamu tidak bisa mengklaim barang milikmu sendiri',
      );
    }
    if (item.status != ItemStatus.open) {
      throw const ClaimException('Barang sudah tidak bisa diklaim');
    }

    final duplicate = _claims.any(
      (claim) =>
          claim.itemId == itemId &&
          claim.userId == user.id &&
          (claim.status == ClaimStatus.pending ||
              claim.status == ClaimStatus.approved),
    );
    if (duplicate) {
      throw const ClaimException(
        'Kamu sudah mengajukan klaim untuk barang ini',
      );
    }

    var lastId = 0;
    for (final claim in _claims) {
      if (claim.id > lastId) {
        lastId = claim.id;
      }
    }

    final now = _now();
    final claim = Claim(
      id: lastId + 1,
      itemId: itemId,
      userId: user.id,
      userName: user.name,
      message: trimmed,
      status: ClaimStatus.pending,
      evidenceBytes: evidenceBytes,
      createdAt: now,
      updatedAt: now,
    );
    _claims.add(claim);
    await _persist();
    return claim.copyWith(item: item);
  }

  @override
  Future<Claim> updateClaimStatus(int claimId, ClaimStatus status) async {
    await _wait(latency);
    await _ensureLoaded();

    final user = _requireUser();
    if (status == ClaimStatus.pending) {
      throw const ClaimException('Status klaim tidak valid');
    }

    final index = _claims.indexWhere((claim) => claim.id == claimId);
    if (index == -1) {
      throw const ClaimException('Klaim tidak ditemukan');
    }

    final claim = _claims[index];
    final item = await itemRepository.fetchById(claim.itemId);
    if (item == null) {
      throw const ClaimException('Barang tidak ditemukan');
    }
    if (item.reporterId != user.id) {
      throw const ClaimException(
        'Hanya pelapor barang yang bisa mengelola klaim',
      );
    }
    if (claim.status != ClaimStatus.pending) {
      throw const ClaimException('Klaim sudah diproses');
    }

    final now = _now();
    var resolvedItem = item;

    if (status == ClaimStatus.approved) {
      _claims[index] = claim.copyWith(status: status, updatedAt: now);
      for (var i = 0; i < _claims.length; i++) {
        final other = _claims[i];
        if (other.id != claimId &&
            other.itemId == claim.itemId &&
            other.status == ClaimStatus.pending) {
          _claims[i] = other.copyWith(
            status: ClaimStatus.rejected,
            updatedAt: now,
          );
        }
      }
      resolvedItem = await itemRepository.updateItemStatus(
        claim.itemId,
        ItemStatus.claimed,
      );
    } else {
      _claims[index] = claim.copyWith(status: status, updatedAt: now);
    }

    await _persist();
    return _claims[index].copyWith(item: resolvedItem);
  }

  AuthUser _requireUser() {
    final user = currentUser?.call();
    if (user == null) {
      throw const ClaimException('Kamu harus masuk untuk mengelola klaim');
    }
    return user;
  }

  Future<List<Claim>> _withItems(List<Claim> claims) async {
    if (claims.isEmpty) {
      return const [];
    }

    final ids = claims.map((claim) => claim.itemId).toSet().toList();
    final items = await Future.wait(ids.map(itemRepository.fetchById));
    final byId = <int, Item>{};
    for (var i = 0; i < ids.length; i++) {
      final item = items[i];
      if (item != null) {
        byId[ids[i]] = item;
      }
    }
    return [
      for (final claim in claims)
        if (byId[claim.itemId] != null)
          claim.copyWith(item: byId[claim.itemId])
        else
          claim,
    ];
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) {
      return;
    }
    _loaded = true;

    final storage = this.storage;
    if (storage == null) {
      return;
    }

    try {
      final raw = await storage.read(storageKey);
      if (raw == null || raw.isEmpty) {
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return;
      }
      final restored = <Claim>[];
      for (final entry in decoded) {
        if (entry is! Map<String, dynamic>) {
          continue;
        }
        final claim = _claimFromJson(entry);
        if (claim != null) {
          restored.add(claim);
        }
      }
      if (restored.isNotEmpty) {
        _claims
          ..clear()
          ..addAll(restored);
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    final storage = this.storage;
    if (storage == null) {
      return;
    }

    try {
      await storage.write(
        storageKey,
        jsonEncode(_claims.map(_claimToJson).toList()),
      );
    } catch (_) {}
  }

  Map<String, dynamic> _claimToJson(Claim claim) {
    return {
      'id': claim.id,
      'itemId': claim.itemId,
      'userId': claim.userId,
      'userName': claim.userName,
      'message': claim.message,
      'status': claim.status.name,
      'createdAt': claim.createdAt.toIso8601String(),
      'updatedAt': claim.updatedAt.toIso8601String(),
      if (claim.evidenceBytes != null)
        'evidence': base64Encode(claim.evidenceBytes!),
    };
  }

  Claim? _claimFromJson(Map<String, dynamic> json) {
    try {
      final createdAt = DateTime.tryParse(json['createdAt'] as String);
      final updatedAt = DateTime.tryParse(json['updatedAt'] as String);
      if (createdAt == null || updatedAt == null) {
        return null;
      }

      final evidence = json['evidence'] as String?;
      return Claim(
        id: json['id'] as int,
        itemId: json['itemId'] as int,
        userId: json['userId'] as int,
        userName: json['userName'] as String,
        message: json['message'] as String,
        status: ClaimStatus.values.byName(json['status'] as String),
        evidenceBytes: evidence == null ? null : base64Decode(evidence),
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _wait(Duration duration) async {
    if (duration > Duration.zero) {
      await Future<void>.delayed(duration);
    }
  }
}
