import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/features/claims/data/api_claim_repository.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/domain/claim_exception.dart';
import 'package:laporin/features/items/domain/item.dart';

http.Response _json(Object? body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _itemJson({
  int id = 12,
  String status = 'open',
  String title = 'Kunci motor dengan gantungan biru',
}) {
  return {
    'id': id,
    'user_id': 2,
    'category_id': 3,
    'type': 'found',
    'title': title,
    'description': 'Ditemukan di parkiran Gedung D.',
    'location': 'Parkiran Gedung D',
    'date': '2026-12-14',
    'image_url': null,
    'status': status,
    'user': {'id': 2, 'name': 'Siti Rahayu', 'phone': '081234567802'},
    'category': {'id': 3, 'name': 'Kunci'},
    'created_at': '2026-12-14 09:00:00',
    'updated_at': '2026-12-14 09:00:00',
  };
}

Map<String, dynamic> _claimJson({
  int id = 9,
  int itemId = 12,
  String status = 'pending',
  String message = 'Gantungan huruf B biru dengan dua kunci.',
  String? evidenceUrl = 'http://api.test/storage/claims/bukti.jpg',
  Map<String, dynamic>? item,
  Map<String, dynamic>? user = const {
    'id': 4,
    'name': 'Dewi Lestari',
    'phone': '081234567804',
  },
}) {
  return {
    'id': id,
    'item_id': itemId,
    'user_id': 4,
    'message': message,
    'evidence_url': evidenceUrl,
    'status': status,
    'user': ?user,
    'item': ?item,
    'created_at': '2026-12-15 10:20:00',
    'updated_at': '2026-12-15 10:20:00',
  };
}

ApiClaimRepository createRepository(MockClientHandler handler) {
  final client = ApiClient(
    baseUrl: 'http://api.test/api',
    httpClient: MockClient(handler),
    tokenProvider: () async => 'token-abc',
  );
  return ApiClaimRepository(client: client);
}

Matcher throwsClaimMessage(String message) {
  return throwsA(
    isA<ClaimException>().having((error) => error.message, 'message', message),
  );
}

void main() {
  test('fetchMyClaims memetakan klaim beserta barang dan bukti', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/claims');
      expect(request.headers['authorization'], 'Bearer token-abc');
      return _json({
        'success': true,
        'message': 'Data klaim saya berhasil diambil',
        'data': [
          _claimJson(item: _itemJson()),
          _claimJson(id: 8, evidenceUrl: null, item: _itemJson(id: 15)),
        ],
      });
    });

    final claims = await repository.fetchMyClaims();

    expect(claims, hasLength(2));
    final claim = claims.first;
    expect(claim.id, 9);
    expect(claim.itemId, 12);
    expect(claim.userId, 4);
    expect(claim.userName, 'Dewi Lestari');
    expect(claim.message, 'Gantungan huruf B biru dengan dua kunci.');
    expect(claim.status, ClaimStatus.pending);
    expect(claim.createdAt, DateTime(2026, 12, 15, 10, 20));
    expect(claim.updatedAt, DateTime(2026, 12, 15, 10, 20));
    expect(claim.evidenceUrl, 'http://api.test/storage/claims/bukti.jpg');
    expect(claim.item?.title, 'Kunci motor dengan gantungan biru');
    expect(claim.item?.category.name, 'Kunci');
    expect(claim.item?.reporterName, 'Siti Rahayu');
    expect(claims.last.evidenceUrl, isNull);
  });

  test('fetchClaimsForItem memakai endpoint klaim barang dan bukti', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/items/12/claims');
      return _json({
        'success': true,
        'message': 'Data klaim barang berhasil diambil',
        'data': [_claimJson(status: 'approved')],
      });
    });

    final claims = await repository.fetchClaimsForItem(12);

    expect(claims, hasLength(1));
    expect(claims.single.status, ClaimStatus.approved);
    expect(claims.single.userName, 'Dewi Lestari');
    expect(claims.single.item, isNull);
  });

  test('fetchClaimsForItem memetakan 403, 404, dan sesi berakhir', () async {
    final forbidden = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Anda tidak memiliki akses untuk aksi ini',
        'data': null,
      }, status: 403);
    });
    await expectLater(
      forbidden.fetchClaimsForItem(12),
      throwsClaimMessage('Kamu tidak berhak melihat klaim barang ini'),
    );

    final missing = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Data tidak ditemukan',
        'data': null,
      }, status: 404);
    });
    await expectLater(
      missing.fetchClaimsForItem(999),
      throwsClaimMessage('Barang tidak ditemukan'),
    );

    final unauthorized = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Silakan login terlebih dahulu',
        'data': null,
      }, status: 401);
    });
    await expectLater(
      unauthorized.fetchMyClaims(),
      throwsClaimMessage('Sesi berakhir, silakan masuk lagi'),
    );
  });

  test('submitClaim mengirim multipart dengan pesan dan foto bukti', () async {
    final requests = <http.Request>[];
    final repository = createRepository((request) async {
      requests.add(request);
      return _json({
        'success': true,
        'message': 'Klaim berhasil dikirim',
        'data': _claimJson(item: _itemJson()),
      }, status: 201);
    });

    final claim = await repository.submitClaim(
      itemId: 12,
      message: '  Gantungan huruf B biru.  ',
      evidenceBytes: Uint8List.fromList([1, 2, 3]),
      evidenceName: 'bukti.png',
    );

    expect(claim.id, 9);
    expect(claim.message, 'Gantungan huruf B biru dengan dua kunci.');
    expect(claim.item?.id, 12);
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/api/items/12/claims');
    expect(request.headers['authorization'], 'Bearer token-abc');
    expect(request.headers['content-type'], contains('multipart/form-data'));
    final body = utf8.decode(request.bodyBytes, allowMalformed: true);
    expect(body, contains('name="message"'));
    expect(body, contains('Gantungan huruf B biru.'));
    expect(body, contains('name="evidence"'));
    expect(body, contains('filename="bukti.png"'));
    expect(body, contains('content-type: image/png'));
  });

  test('submitClaim tanpa foto mengirim field pesan saja', () async {
    final requests = <http.Request>[];
    final repository = createRepository((request) async {
      requests.add(request);
      return _json({
        'success': true,
        'message': 'Klaim berhasil dikirim',
        'data': _claimJson(evidenceUrl: null, item: _itemJson()),
      }, status: 201);
    });

    final claim = await repository.submitClaim(
      itemId: 12,
      message: 'Tas hitam dengan pin kampus.',
    );

    expect(claim.evidenceUrl, isNull);
    final body = utf8.decode(requests.single.bodyBytes, allowMalformed: true);
    expect(body, contains('name="message"'));
    expect(body, isNot(contains('name="evidence"')));
  });

  test('submitClaim memetakan error validasi dan aturan klaim', () async {
    final invalidMessage = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Data yang dikirim tidak valid',
        'data': {
          'message': [
            'The message field must not be greater than 1000 characters.',
          ],
        },
      }, status: 422);
    });
    await expectLater(
      invalidMessage.submitClaim(itemId: 12, message: 'a' * 1001),
      throwsClaimMessage('Pesan klaim tidak valid'),
    );

    final invalidEvidence = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Data yang dikirim tidak valid',
        'data': {
          'evidence': [
            'The evidence field must not be greater than 5120 kilobytes.',
          ],
        },
      }, status: 422);
    });
    await expectLater(
      invalidEvidence.submitClaim(
        itemId: 12,
        message: 'Tas hitam.',
        evidenceBytes: Uint8List.fromList([1]),
      ),
      throwsClaimMessage('Foto bukti tidak valid (maks. 5 MB, JPG/PNG/WEBP)'),
    );

    final ownItem = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Kamu tidak bisa mengklaim barang milikmu sendiri',
        'data': null,
      }, status: 403);
    });
    await expectLater(
      ownItem.submitClaim(itemId: 12, message: 'Milik saya.'),
      throwsClaimMessage('Kamu tidak bisa mengklaim barang milikmu sendiri'),
    );

    final duplicate = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Kamu sudah mengajukan klaim untuk barang ini',
        'data': null,
      }, status: 422);
    });
    await expectLater(
      duplicate.submitClaim(itemId: 12, message: 'Klaim kedua.'),
      throwsClaimMessage('Kamu sudah mengajukan klaim untuk barang ini'),
    );
  });

  test(
    'submitClaim memetakan error pesan dan bukti ke field masing-masing',
    () async {
      final repository = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'message': [
              'The message field must not be greater than 1000 characters.',
            ],
            'evidence': ['The evidence field must be an image.'],
          },
        }, status: 422);
      });

      await expectLater(
        repository.submitClaim(
          itemId: 12,
          message: 'a' * 1001,
          evidenceBytes: Uint8List.fromList([1]),
        ),
        throwsA(
          isA<ClaimException>().having(
            (error) => error.fieldErrors,
            'fieldErrors',
            {
              'message': 'Pesan klaim tidak valid',
              'evidence': 'Foto bukti tidak valid (maks. 5 MB, JPG/PNG/WEBP)',
            },
          ),
        ),
      );
    },
  );

  test('updateClaimStatus mengirim PATCH dan memetakan hasil', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/claims/9/status');
      expect(request.headers['authorization'], 'Bearer token-abc');
      expect(jsonDecode(request.body), {'status': 'approved'});
      return _json({
        'success': true,
        'message': 'Klaim berhasil disetujui',
        'data': _claimJson(
          status: 'approved',
          item: _itemJson(status: 'claimed'),
        ),
      });
    });

    final claim = await repository.updateClaimStatus(9, ClaimStatus.approved);

    expect(claim.status, ClaimStatus.approved);
    expect(claim.item?.status, ItemStatus.claimed);
  });

  test('updateClaimStatus memvalidasi status dan meneruskan error', () async {
    var called = false;
    final repository = createRepository((request) async {
      called = true;
      return _json({
        'success': false,
        'message': 'Klaim sudah diproses',
        'data': null,
      }, status: 422);
    });

    await expectLater(
      repository.updateClaimStatus(9, ClaimStatus.pending),
      throwsClaimMessage('Status klaim tidak valid'),
    );
    expect(called, isFalse);

    await expectLater(
      repository.updateClaimStatus(9, ClaimStatus.approved),
      throwsClaimMessage('Klaim sudah diproses'),
    );

    final missing = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Data tidak ditemukan',
        'data': null,
      }, status: 404);
    });
    await expectLater(
      missing.updateClaimStatus(999, ClaimStatus.rejected),
      throwsClaimMessage('Klaim tidak ditemukan'),
    );

    final serverError = createRepository((request) async {
      return http.Response('Server error', 500);
    });
    await expectLater(
      serverError.fetchMyClaims(),
      throwsClaimMessage('Terjadi kesalahan pada server'),
    );
  });
}
