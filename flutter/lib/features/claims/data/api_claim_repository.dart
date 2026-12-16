import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/core/api/api_exception.dart';
import 'package:laporin/features/claims/data/claim_repository.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/domain/claim_exception.dart';
import 'package:laporin/features/items/data/item_mapper.dart';

class ApiClaimRepository implements ClaimRepository {
  ApiClaimRepository({required this.client});

  final ApiClient client;

  @override
  Future<List<Claim>> fetchMyClaims() async {
    try {
      final response = await client.get('/claims');
      final data = response['data'];
      if (data is! List) {
        return const [];
      }
      return List.unmodifiable(
        data.whereType<Map<String, dynamic>>().map(_claimFromJson),
      );
    } on ApiException catch (error) {
      throw _authError(error);
    } catch (_) {
      throw const ClaimException('Gagal memuat klaim. Coba lagi.');
    }
  }

  @override
  Future<List<Claim>> fetchClaimsForItem(int itemId) async {
    try {
      final response = await client.get('/items/$itemId/claims');
      final data = response['data'];
      if (data is! List) {
        return const [];
      }
      return List.unmodifiable(
        data.whereType<Map<String, dynamic>>().map(_claimFromJson),
      );
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        throw const ClaimException('Sesi berakhir, silakan masuk lagi');
      }
      if (error.statusCode == 403) {
        throw const ClaimException(
          'Kamu tidak berhak melihat klaim barang ini',
        );
      }
      if (error.statusCode == 404) {
        throw const ClaimException('Barang tidak ditemukan');
      }
      throw ClaimException(error.message);
    } catch (_) {
      throw const ClaimException('Gagal memuat klaim. Coba lagi.');
    }
  }

  @override
  Future<Claim> submitClaim({
    required int itemId,
    required String message,
    Uint8List? evidenceBytes,
    String? evidenceName,
  }) async {
    final fields = <String, String>{'message': message.trim()};
    final files = <http.MultipartFile>[];
    if (evidenceBytes != null) {
      final name = (evidenceName == null || evidenceName.trim().isEmpty)
          ? 'bukti.jpg'
          : evidenceName.trim();
      files.add(
        http.MultipartFile.fromBytes(
          'evidence',
          evidenceBytes,
          filename: name,
          contentType: _imageMediaType(name),
        ),
      );
    }

    try {
      final response = await client.multipart(
        'POST',
        '/items/$itemId/claims',
        fields: fields,
        files: files,
      );
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const ClaimException('Gagal mengirim klaim. Coba lagi.');
      }
      return _claimFromJson(data);
    } on ClaimException {
      rethrow;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        throw const ClaimException('Sesi berakhir, silakan masuk lagi');
      }
      if (error.statusCode == 422) {
        final raw = error.fieldErrors;
        final fields = <String, String>{};
        if (raw.containsKey('message')) {
          fields['message'] = 'Pesan klaim tidak valid';
        }
        if (raw.containsKey('evidence')) {
          fields['evidence'] =
              'Foto bukti tidak valid (maks. 5 MB, JPG/PNG/WEBP)';
        }
        if (fields.isNotEmpty) {
          throw ClaimException(fields.values.first, fieldErrors: fields);
        }
      }
      throw ClaimException(error.message);
    } catch (_) {
      throw const ClaimException('Gagal mengirim klaim. Coba lagi.');
    }
  }

  @override
  Future<Claim> updateClaimStatus(int claimId, ClaimStatus status) async {
    if (status == ClaimStatus.pending) {
      throw const ClaimException('Status klaim tidak valid');
    }
    try {
      final response = await client.patch(
        '/claims/$claimId/status',
        body: {'status': status.name},
      );
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const ClaimException('Gagal memproses klaim. Coba lagi.');
      }
      return _claimFromJson(data);
    } on ClaimException {
      rethrow;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        throw const ClaimException('Sesi berakhir, silakan masuk lagi');
      }
      if (error.statusCode == 404) {
        throw const ClaimException('Klaim tidak ditemukan');
      }
      throw ClaimException(error.message);
    } catch (_) {
      throw const ClaimException('Gagal memproses klaim. Coba lagi.');
    }
  }

  ClaimException _authError(ApiException error) {
    if (error.statusCode == 401) {
      return const ClaimException('Sesi berakhir, silakan masuk lagi');
    }
    return ClaimException(error.message);
  }
}

Claim _claimFromJson(Map<String, dynamic> json) {
  final user = json['user'];
  final rawItem = json['item'];
  final evidenceUrl = json['evidence_url'];
  final createdAt = DateTime.parse(json['created_at'] as String);
  final updatedAt = json['updated_at'];

  return Claim(
    id: json['id'] as int,
    itemId: json['item_id'] as int,
    userId: user is Map<String, dynamic>
        ? user['id'] as int
        : json['user_id'] as int,
    userName: user is Map<String, dynamic>
        ? user['name'] as String? ?? 'Pengguna'
        : 'Pengguna',
    message: json['message'] as String,
    status: ClaimStatus.values.byName(json['status'] as String),
    evidenceUrl: evidenceUrl is String && evidenceUrl.isNotEmpty
        ? evidenceUrl
        : null,
    item: rawItem is Map<String, dynamic> ? itemFromJson(rawItem) : null,
    createdAt: createdAt,
    updatedAt: updatedAt is String
        ? DateTime.tryParse(updatedAt) ?? createdAt
        : createdAt,
  );
}

MediaType _imageMediaType(String name) {
  final dot = name.lastIndexOf('.');
  final extension = dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
  return switch (extension) {
    'png' => MediaType('image', 'png'),
    'webp' => MediaType('image', 'webp'),
    _ => MediaType('image', 'jpeg'),
  };
}
