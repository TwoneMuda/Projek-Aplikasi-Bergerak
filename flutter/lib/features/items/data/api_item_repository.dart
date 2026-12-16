import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/core/api/api_exception.dart';
import 'package:laporin/features/items/data/item_repository.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_exception.dart';
import 'package:laporin/features/items/domain/item_query.dart';

class ApiItemRepository implements ItemRepository {
  ApiItemRepository({required this.client});

  final ApiClient client;

  @override
  Future<List<Item>> fetchItems(ItemQuery query) async {
    final params = <String, String>{
      if (query.type != null) 'type': query.type!.name,
      if (query.categoryId != null) 'category_id': '${query.categoryId}',
      if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
    };
    try {
      final data = await _fetchAllPages('/items', params);
      return List.unmodifiable(data.map(_itemFromJson));
    } on ApiException catch (error) {
      throw _itemError(error);
    }
  }

  @override
  Future<Item?> fetchById(int id) async {
    try {
      final response = await client.get('/items/$id');
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        return null;
      }
      return _itemFromJson(data);
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return null;
      }
      throw _itemError(error);
    }
  }

  @override
  Future<List<Item>> fetchMyItems() async {
    try {
      final data = await _fetchAllPages('/my-items', const {});
      return List.unmodifiable(data.map(_itemFromJson));
    } on ApiException catch (error) {
      throw _itemError(error);
    }
  }

  @override
  Future<Item> createItem(ItemDraft draft) async {
    final fields = <String, String>{
      'category_id': '${draft.categoryId}',
      'type': draft.type.name,
      'title': draft.title,
      'description': draft.description,
      'location': draft.location,
      'date': _formatDate(draft.date),
    };
    final files = <http.MultipartFile>[];
    final bytes = draft.imageBytes;
    if (bytes != null) {
      final name = (draft.imageName == null || draft.imageName!.isEmpty)
          ? 'foto.jpg'
          : draft.imageName!;
      files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: name,
          contentType: _imageMediaType(name),
        ),
      );
    }

    try {
      final response = await client.multipart(
        'POST',
        '/items',
        fields: fields,
        files: files,
      );
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const ItemException('Gagal mengirim laporan. Coba lagi.');
      }
      return _itemFromJson(data);
    } on ItemException {
      rethrow;
    } on ApiException catch (error) {
      if (error.statusCode == 422) {
        throw ItemException(_createErrorMessage(error));
      }
      throw _itemError(error);
    } catch (_) {
      throw const ItemException('Gagal mengirim laporan. Coba lagi.');
    }
  }

  @override
  Future<Item> updateItemStatus(int id, ItemStatus status) async {
    try {
      final response = await client.patch(
        '/items/$id/status',
        body: {'status': status.name},
      );
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const ItemException('Gagal memperbarui status barang');
      }
      return _itemFromJson(data);
    } on ItemException {
      rethrow;
    } on ApiException catch (error) {
      throw _itemError(error);
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAllPages(
    String path,
    Map<String, String> query,
  ) async {
    final results = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final response = await client.get(
        path,
        query: {...query, 'page': '$page'},
      );
      final data = response['data'];
      if (data is List) {
        results.addAll(data.whereType<Map<String, dynamic>>());
      }
      final meta = response['meta'];
      final lastPage = meta is Map<String, dynamic> ? meta['last_page'] : null;
      if (lastPage is int && page < lastPage) {
        page++;
      } else {
        break;
      }
    }
    return results;
  }

  ItemException _itemError(ApiException error) {
    if (error.statusCode == 401) {
      return const ItemException('Sesi berakhir, silakan masuk lagi');
    }
    return ItemException(error.message);
  }

  String _createErrorMessage(ApiException error) {
    if (error.errorFor('title') != null) {
      return 'Judul laporan tidak valid';
    }
    if (error.errorFor('description') != null) {
      return 'Deskripsi tidak valid';
    }
    if (error.errorFor('location') != null) {
      return 'Lokasi tidak valid';
    }
    if (error.errorFor('category_id') != null) {
      return 'Kategori tidak ditemukan';
    }
    if (error.errorFor('date') != null) {
      return 'Tanggal tidak valid';
    }
    if (error.errorFor('image') != null) {
      return 'Foto barang tidak valid (maks. 5 MB, JPG/PNG/WEBP)';
    }
    return error.message;
  }
}

class ApiCategoryRepository implements CategoryRepository {
  ApiCategoryRepository({required this.client});

  final ApiClient client;

  @override
  Future<List<Category>> fetchCategories() async {
    try {
      final response = await client.get('/categories');
      final data = response['data'];
      if (data is! List) {
        return const [];
      }
      return List.unmodifiable(
        data.whereType<Map<String, dynamic>>().map(_categoryFromJson),
      );
    } on ApiException catch (error) {
      throw ItemException(error.message);
    }
  }
}

Category _categoryFromJson(Map<String, dynamic> json) {
  final name = json['name'] as String? ?? 'Lainnya';
  return Category(id: json['id'] as int, name: name, kind: _categoryKind(name));
}

CategoryKind _categoryKind(String name) {
  return switch (name.toLowerCase()) {
    'elektronik' || 'hp' => CategoryKind.electronics,
    'dompet' || 'tas' || 'dompet & tas' => CategoryKind.bag,
    'kunci' => CategoryKind.key,
    'dokumen' => CategoryKind.document,
    'pakaian' => CategoryKind.clothing,
    _ => CategoryKind.other,
  };
}

Item _itemFromJson(Map<String, dynamic> json) {
  final rawCategory = json['category'];
  final category = rawCategory is Map<String, dynamic>
      ? _categoryFromJson(rawCategory)
      : Category(
          id: json['category_id'] as int? ?? 0,
          name: 'Lainnya',
          kind: CategoryKind.other,
        );
  final rawUser = json['user'];
  final user = rawUser is Map<String, dynamic> ? rawUser : null;
  final imageUrl = json['image_url'];

  return Item(
    id: json['id'] as int,
    type: ItemType.values.byName(json['type'] as String),
    title: json['title'] as String,
    description: json['description'] as String,
    location: json['location'] as String,
    date: DateTime.parse(json['date'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    status: ItemStatus.values.byName(json['status'] as String),
    category: category,
    reporterId: user?['id'] as int? ?? json['user_id'] as int,
    reporterName: user?['name'] as String? ?? 'Pengguna',
    imageUrl: imageUrl is String && imageUrl.isNotEmpty ? imageUrl : null,
  );
}

String _formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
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
