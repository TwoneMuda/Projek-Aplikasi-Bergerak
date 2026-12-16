import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/core/api/api_exception.dart';
import 'package:laporin/features/items/data/item_mapper.dart';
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
      return List.unmodifiable(data.map(itemFromJson));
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
      return itemFromJson(data);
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
      return List.unmodifiable(data.map(itemFromJson));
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
      return itemFromJson(data);
    } on ItemException {
      rethrow;
    } on ApiException catch (error) {
      if (error.statusCode == 422) {
        throw _createError(error);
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
      return itemFromJson(data);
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

  ItemException _createError(ApiException error) {
    final raw = error.fieldErrors;
    final fields = <String, String>{};
    if (raw.containsKey('title')) {
      fields['title'] = 'Judul laporan tidak valid';
    }
    if (raw.containsKey('description')) {
      fields['description'] = 'Deskripsi tidak valid';
    }
    if (raw.containsKey('location')) {
      fields['location'] = 'Lokasi tidak valid';
    }
    if (raw.containsKey('category_id')) {
      fields['categoryId'] = 'Kategori tidak ditemukan';
    }
    if (raw.containsKey('date')) {
      fields['date'] = 'Tanggal tidak valid';
    }
    if (raw.containsKey('type')) {
      fields['type'] = 'Jenis laporan tidak valid';
    }
    if (raw.containsKey('image')) {
      fields['image'] = 'Foto barang tidak valid (maks. 5 MB, JPG/PNG/WEBP)';
    }
    if (fields.isEmpty) {
      return ItemException(error.message);
    }
    return ItemException(fields.values.first, fieldErrors: fields);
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
        data.whereType<Map<String, dynamic>>().map(categoryFromJson),
      );
    } on ApiException catch (error) {
      throw ItemException(error.message);
    }
  }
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
