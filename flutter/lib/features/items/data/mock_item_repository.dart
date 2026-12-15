import 'dart:convert';

import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';
import 'package:laporin/features/items/data/item_repository.dart';
import 'package:laporin/features/items/data/mock_catalog.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_exception.dart';
import 'package:laporin/features/items/domain/item_query.dart';

class MockItemRepository implements ItemRepository {
  MockItemRepository({
    this.latency = const Duration(milliseconds: 220),
    this.currentUser,
    this.storage,
    this.storageKey = 'laporin.items.custom',
    List<Item>? seedItems,
  }) : _items = [...(seedItems ?? mockItems)];

  final Duration latency;
  final AuthUser? Function()? currentUser;
  final KeyValueStorage? storage;
  final String storageKey;
  final List<Item> _items;
  final Set<int> _customIds = {};
  final Map<int, ItemStatus> _statusOverrides = {};
  bool _loaded = false;

  String get _statusKey => '$storageKey.status';

  @override
  Future<List<Item>> fetchItems(ItemQuery query) async {
    await _wait(latency);
    await _ensureLoaded();

    final search = query.search.trim().toLowerCase();
    final results = _items.where((item) {
      if (query.type != null && item.type != query.type) {
        return false;
      }
      if (query.categoryId != null && item.category.id != query.categoryId) {
        return false;
      }
      if (search.isNotEmpty) {
        final haystack =
            '${item.title} ${item.description} ${item.location} ${item.category.name}'
                .toLowerCase();
        if (!haystack.contains(search)) {
          return false;
        }
      }
      return true;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return List.unmodifiable(results);
  }

  @override
  Future<Item?> fetchById(int id) async {
    await _wait(latency);
    await _ensureLoaded();

    for (final item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<List<Item>> fetchMyItems() async {
    await _wait(latency);
    await _ensureLoaded();

    final user = currentUser?.call();
    if (user == null) {
      return const [];
    }

    return List.unmodifiable(
      _items.where((item) => item.reporterId == user.id).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  @override
  Future<Item> createItem(ItemDraft draft) async {
    await _wait(latency);
    await _ensureLoaded();

    final user = currentUser?.call();
    if (user == null) {
      throw const ItemException('Kamu harus masuk untuk membuat laporan');
    }

    Category? category;
    for (final item in mockCategories) {
      if (item.id == draft.categoryId) {
        category = item;
        break;
      }
    }
    if (category == null) {
      throw const ItemException('Kategori tidak ditemukan');
    }

    var lastId = 0;
    for (final item in _items) {
      if (item.id > lastId) {
        lastId = item.id;
      }
    }

    final item = Item(
      id: lastId + 1,
      type: draft.type,
      title: draft.title,
      description: draft.description,
      location: draft.location,
      date: draft.date,
      createdAt: DateTime.now(),
      status: ItemStatus.open,
      category: category,
      reporterId: user.id,
      reporterName: user.name,
      imageBytes: draft.imageBytes,
    );
    _items.add(item);
    _customIds.add(item.id);
    await _persist();
    return item;
  }

  @override
  Future<Item> updateItemStatus(int id, ItemStatus status) async {
    await _wait(latency);
    await _ensureLoaded();

    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) {
      throw const ItemException('Barang tidak ditemukan');
    }

    final updated = _items[index].copyWith(status: status);
    _items[index] = updated;
    if (_customIds.contains(id)) {
      await _persist();
    } else {
      _statusOverrides[id] = status;
      await _persistStatusOverrides();
    }
    return updated;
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
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final existingIds = _items.map((item) => item.id).toSet();
          for (final entry in decoded) {
            if (entry is! Map<String, dynamic>) {
              continue;
            }
            final item = _itemFromJson(entry);
            if (item == null || existingIds.contains(item.id)) {
              continue;
            }
            _items.add(item);
            _customIds.add(item.id);
          }
        }
      }
    } catch (_) {}

    try {
      final raw = await storage.read(_statusKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            final id = int.tryParse(entry.key);
            final status = ItemStatus.values.asNameMap()[entry.value];
            if (id == null || status == null) {
              continue;
            }
            final index = _items.indexWhere((item) => item.id == id);
            if (index != -1) {
              _items[index] = _items[index].copyWith(status: status);
              _statusOverrides[id] = status;
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    final storage = this.storage;
    if (storage == null) {
      return;
    }

    final payload = _items
        .where((item) => _customIds.contains(item.id))
        .map(_itemToJson)
        .toList();
    try {
      await storage.write(storageKey, jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _persistStatusOverrides() async {
    final storage = this.storage;
    if (storage == null) {
      return;
    }

    final payload = {
      for (final entry in _statusOverrides.entries)
        entry.key.toString(): entry.value.name,
    };
    try {
      await storage.write(_statusKey, jsonEncode(payload));
    } catch (_) {}
  }

  Map<String, dynamic> _itemToJson(Item item) {
    return {
      'id': item.id,
      'type': item.type.name,
      'title': item.title,
      'description': item.description,
      'location': item.location,
      'date': item.date.toIso8601String(),
      'createdAt': item.createdAt.toIso8601String(),
      'status': item.status.name,
      'categoryId': item.category.id,
      'reporterId': item.reporterId,
      'reporterName': item.reporterName,
      if (item.imageBytes != null) 'image': base64Encode(item.imageBytes!),
    };
  }

  Item? _itemFromJson(Map<String, dynamic> json) {
    try {
      final categoryId = json['categoryId'] as int;
      Category? category;
      for (final entry in mockCategories) {
        if (entry.id == categoryId) {
          category = entry;
          break;
        }
      }
      if (category == null) {
        return null;
      }

      final date = DateTime.tryParse(json['date'] as String);
      final createdAt = DateTime.tryParse(json['createdAt'] as String);
      if (date == null || createdAt == null) {
        return null;
      }

      final image = json['image'] as String?;
      return Item(
        id: json['id'] as int,
        type: ItemType.values.byName(json['type'] as String),
        title: json['title'] as String,
        description: json['description'] as String,
        location: json['location'] as String,
        date: date,
        createdAt: createdAt,
        status: ItemStatus.values.byName(json['status'] as String),
        category: category,
        reporterId: json['reporterId'] as int,
        reporterName: json['reporterName'] as String,
        imageBytes: image == null ? null : base64Decode(image),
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

class MockCategoryRepository implements CategoryRepository {
  const MockCategoryRepository({
    this.latency = const Duration(milliseconds: 80),
  });

  final Duration latency;

  @override
  Future<List<Category>> fetchCategories() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return mockCategories;
  }
}
