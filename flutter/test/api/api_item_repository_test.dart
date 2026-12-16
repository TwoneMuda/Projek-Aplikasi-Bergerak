import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/features/items/data/api_item_repository.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_exception.dart';
import 'package:laporin/features/items/domain/item_query.dart';

http.Response _json(Object? body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _itemJson({
  int id = 7,
  String type = 'found',
  String status = 'open',
  String title = 'HP ditemukan di kantin',
}) {
  return {
    'id': id,
    'user_id': 2,
    'category_id': 2,
    'type': type,
    'title': title,
    'description': 'HP warna putih dengan casing bening.',
    'location': 'Kantin Fakultas Teknik',
    'date': '2026-12-15',
    'image_url': 'http://api.test/storage/items/hp.jpg',
    'status': status,
    'user': {'id': 2, 'name': 'Siti Rahayu', 'phone': '081234567802'},
    'category': {'id': 2, 'name': 'HP'},
    'created_at': '2026-12-15 08:30:00',
    'updated_at': '2026-12-15 08:30:00',
  };
}

ApiItemRepository createRepository(
  MockClientHandler handler, {
  String? token = 'token-abc',
}) {
  final client = ApiClient(
    baseUrl: 'http://api.test/api',
    httpClient: MockClient(handler),
    tokenProvider: () async => token,
  );
  return ApiItemRepository(client: client);
}

void main() {
  test(
    'fetchItems mengirim filter, mengikuti halaman, dan memetakan data',
    () async {
      final requests = <http.Request>[];
      final repository = createRepository((request) async {
        requests.add(request);
        expect(request.headers['authorization'], 'Bearer token-abc');
        final page = request.url.queryParameters['page'];
        if (page == '1') {
          return _json({
            'success': true,
            'message': 'Data barang berhasil diambil',
            'data': [_itemJson(id: 7), _itemJson(id: 6, title: 'Tas')],
            'meta': {'current_page': 1, 'last_page': 2},
          });
        }
        return _json({
          'success': true,
          'message': 'Data barang berhasil diambil',
          'data': [_itemJson(id: 5, title: 'Dompet')],
          'meta': {'current_page': 2, 'last_page': 2},
        });
      });

      final items = await repository.fetchItems(
        const ItemQuery(type: ItemType.found, categoryId: 2, search: 'kantin'),
      );

      expect(requests, hasLength(2));
      expect(requests.first.url.path, '/api/items');
      expect(requests.first.url.queryParameters, {
        'type': 'found',
        'category_id': '2',
        'search': 'kantin',
        'page': '1',
      });
      expect(requests.last.url.queryParameters['page'], '2');
      expect(items.map((item) => item.id), [7, 6, 5]);
      final item = items.first;
      expect(item.type, ItemType.found);
      expect(item.status, ItemStatus.open);
      expect(item.title, 'HP ditemukan di kantin');
      expect(item.date, DateTime(2026, 12, 15));
      expect(item.createdAt, DateTime(2026, 12, 15, 8, 30));
      expect(item.category.id, 2);
      expect(item.category.name, 'HP');
      expect(item.category.kind, CategoryKind.electronics);
      expect(item.reporterId, 2);
      expect(item.reporterName, 'Siti Rahayu');
      expect(item.imageUrl, 'http://api.test/storage/items/hp.jpg');
    },
  );

  test('fetchById mengembalikan item dan null untuk 404', () async {
    final found = createRepository((request) async {
      expect(request.url.path, '/api/items/7');
      return _json({
        'success': true,
        'message': 'Detail barang berhasil diambil',
        'data': _itemJson(),
      });
    });
    expect((await found.fetchById(7))!.title, 'HP ditemukan di kantin');

    final missing = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Data tidak ditemukan',
        'data': null,
      }, status: 404);
    });
    expect(await missing.fetchById(999), isNull);
  });

  test('fetchMyItems memakai endpoint my-items', () async {
    final repository = createRepository((request) async {
      expect(request.url.path, '/api/my-items');
      expect(request.url.queryParameters['page'], '1');
      return _json({
        'success': true,
        'message': 'Data barang saya berhasil diambil',
        'data': [_itemJson(type: 'lost', status: 'claimed')],
        'meta': {'last_page': 1},
      });
    });

    final items = await repository.fetchMyItems();

    expect(items, hasLength(1));
    expect(items.first.type, ItemType.lost);
    expect(items.first.status, ItemStatus.claimed);
  });

  test('createItem mengirim multipart dengan foto dan data laporan', () async {
    final requests = <http.Request>[];
    final repository = createRepository((request) async {
      requests.add(request);
      return _json({
        'success': true,
        'message': 'Barang berhasil ditambahkan',
        'data': _itemJson(id: 20, title: 'Kalkulator ilmiah'),
      }, status: 201);
    });

    final item = await repository.createItem(
      ItemDraft(
        type: ItemType.found,
        categoryId: 2,
        title: 'Kalkulator ilmiah',
        description: 'Ditemukan di meja perpustakaan.',
        location: 'Perpustakaan Pusat',
        date: DateTime(2026, 12, 15),
        imageBytes: Uint8List.fromList([1, 2, 3]),
        imageName: 'bukti.png',
      ),
    );

    expect(item.id, 20);
    expect(item.title, 'Kalkulator ilmiah');
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/api/items');
    expect(request.headers['authorization'], 'Bearer token-abc');
    expect(request.headers['content-type'], contains('multipart/form-data'));
    final body = utf8.decode(request.bodyBytes, allowMalformed: true);
    expect(body, contains('name="category_id"'));
    expect(body, contains('2'));
    expect(body, contains('name="type"'));
    expect(body, contains('found'));
    expect(body, contains('name="date"'));
    expect(body, contains('2026-12-15'));
    expect(body, contains('filename="bukti.png"'));
    expect(body, contains('content-type: image/png'));
  });

  test(
    'createItem tanpa foto dan error validasi memakai pesan Indonesia',
    () async {
      final okRepository = createRepository((request) async {
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        expect(body, isNot(contains('name="image"')));
        return _json({
          'success': true,
          'message': 'Barang berhasil ditambahkan',
          'data': _itemJson(id: 21),
        }, status: 201);
      });

      final draft = ItemDraft(
        type: ItemType.lost,
        categoryId: 2,
        title: 'Dompet',
        description: 'Hilang di kantin.',
        location: 'Kantin',
        date: DateTime(2026, 12, 14),
      );
      expect((await okRepository.createItem(draft)).id, 21);

      final invalidRepository = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'image': [
              'The image field must not be greater than 5120 kilobytes.',
            ],
          },
        }, status: 422);
      });

      await expectLater(
        invalidRepository.createItem(draft),
        throwsA(
          isA<ItemException>().having(
            (error) => error.message,
            'message',
            'Foto barang tidak valid (maks. 5 MB, JPG/PNG/WEBP)',
          ),
        ),
      );
    },
  );

  test(
    'createItem memetakan semua error validasi ke field masing-masing',
    () async {
      final repository = createRepository((request) async {
        return _json({
          'success': false,
          'message': 'Data yang dikirim tidak valid',
          'data': {
            'type': ['The selected type is invalid.'],
            'category_id': ['The selected category id is invalid.'],
            'title': ['The title field is required.'],
            'description': ['The description field is required.'],
            'location': ['The location field is required.'],
            'date': ['The date field must match the format Y-m-d.'],
            'image': ['The image field must be an image.'],
          },
        }, status: 422);
      });

      await expectLater(
        repository.createItem(
          ItemDraft(
            type: ItemType.lost,
            categoryId: 2,
            title: 'Dompet',
            description: 'Hilang di kantin.',
            location: 'Kantin',
            date: DateTime(2026, 12, 14),
          ),
        ),
        throwsA(
          isA<ItemException>().having(
            (error) => error.fieldErrors,
            'fieldErrors',
            {
              'title': 'Judul laporan tidak valid',
              'description': 'Deskripsi tidak valid',
              'location': 'Lokasi tidak valid',
              'categoryId': 'Kategori tidak ditemukan',
              'date': 'Tanggal tidak valid',
              'type': 'Jenis laporan tidak valid',
              'image': 'Foto barang tidak valid (maks. 5 MB, JPG/PNG/WEBP)',
            },
          ),
        ),
      );
    },
  );

  test('updateItemStatus memanggil PATCH status dan memetakan hasil', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/items/7/status');
      expect(jsonDecode(request.body), {'status': 'claimed'});
      return _json({
        'success': true,
        'message': 'Status barang berhasil diperbarui',
        'data': _itemJson(status: 'claimed'),
      });
    });

    final item = await repository.updateItemStatus(7, ItemStatus.claimed);

    expect(item.status, ItemStatus.claimed);
  });

  test('error 401 dan server error diteruskan sebagai ItemException', () async {
    final unauthorized = createRepository((request) async {
      return _json({
        'success': false,
        'message': 'Silakan login terlebih dahulu',
        'data': null,
      }, status: 401);
    });
    await expectLater(
      unauthorized.fetchMyItems(),
      throwsA(
        isA<ItemException>().having(
          (error) => error.message,
          'message',
          'Sesi berakhir, silakan masuk lagi',
        ),
      ),
    );

    final serverError = createRepository((request) async {
      return http.Response('Server error', 500);
    });
    await expectLater(
      serverError.fetchItems(const ItemQuery()),
      throwsA(
        isA<ItemException>().having(
          (error) => error.message,
          'message',
          'Terjadi kesalahan pada server',
        ),
      ),
    );
  });

  test('kategori API dipetakan ke jenis ikon yang sesuai', () async {
    final client = ApiClient(
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/categories');
        return _json({
          'success': true,
          'message': 'Data kategori berhasil diambil',
          'data': [
            {'id': 1, 'name': 'Elektronik'},
            {'id': 2, 'name': 'HP'},
            {'id': 3, 'name': 'Dompet'},
            {'id': 4, 'name': 'Tas'},
            {'id': 5, 'name': 'Kunci'},
            {'id': 6, 'name': 'Dokumen'},
            {'id': 7, 'name': 'Pakaian'},
            {'id': 8, 'name': 'Lainnya'},
          ],
        });
      }),
    );
    final repository = ApiCategoryRepository(client: client);

    final categories = await repository.fetchCategories();

    expect(categories.map((category) => category.kind), [
      CategoryKind.electronics,
      CategoryKind.electronics,
      CategoryKind.bag,
      CategoryKind.bag,
      CategoryKind.key,
      CategoryKind.document,
      CategoryKind.clothing,
      CategoryKind.other,
    ]);
  });
}
