import 'dart:async';
import 'dart:convert';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/inventory_item.dart';
import '../../domain/models/shop_item.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../services/storage_service.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl(this._storage);

  static const String _storageKey = 'piaraku_inventory_v1';

  final StorageService _storage;
  final _controller = StreamController<List<InventoryItem>>.broadcast();
  List<InventoryItem> _items = [];

  @override
  Future<void> init() async {
    final raw = _storage.getString(_storageKey);
    if (raw == null) {
      _items = [
        InventoryItem(
          itemId: GameRules.itemIdBiskuit,
          name: GameRules.itemNameBiskuit,
          type: ShopItemType.food,
          price: GameRules.priceBiskuit,
          quantity: GameRules.initialBiskuitCount,
          acquiredHours: List<int>.filled(
            GameRules.initialBiskuitCount,
            GameRules.initialHour,
          ),
        ),
      ];
      await _persist();
    } else {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _items = decoded
          .map(
            (e) => InventoryItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .where((item) => item.quantity > 0)
          .map((item) {
            final sorted = [...item.acquiredHours]..sort();
            return item.copyWith(acquiredHours: sorted);
          })
          .toList();
    }
    _controller.add(getInventory());
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await _storage.setString(_storageKey, encoded);
  }

  @override
  List<InventoryItem> getInventory() => List.unmodifiable(_items);

  @override
  Stream<List<InventoryItem>> watchInventory() => _controller.stream;

  @override
  int get totalItemCount =>
      _items.fold<int>(0, (sum, item) => sum + item.quantity);

  @override
  bool hasItem(String itemId) =>
      _items.any((item) => item.itemId == itemId && item.quantity > 0);

  @override
  InventoryItem? getItem(String itemId) {
    for (final item in _items) {
      if (item.itemId == itemId && item.quantity > 0) return item;
    }
    return null;
  }

  @override
  Future<void> addItem(ShopItem item, int quantity, int acquiredAtHour) async {
    final existing = getItem(item.id);
    if (existing == null) {
      _items = [
        ..._items,
        InventoryItem(
          itemId: item.id,
          name: item.name,
          type: item.type,
          price: item.price,
          quantity: quantity,
          acquiredHours: List<int>.filled(quantity, acquiredAtHour),
        ),
      ];
    } else {
      final updatedHours = [
        ...existing.acquiredHours,
        ...List<int>.filled(quantity, acquiredAtHour),
      ]..sort();
      _items = [
        for (final entry in _items)
          entry.itemId == item.id
              ? entry.copyWith(
                  quantity: updatedHours.length,
                  acquiredHours: updatedHours,
                )
              : entry,
      ];
    }
    await _persist();
    _controller.add(getInventory());
  }

  @override
  Future<void> consumeItem(String itemId, {int quantity = 1}) async {
    final existing = getItem(itemId);
    if (existing == null || existing.quantity < quantity) {
      throw StateError(GameRules.msgOutOfStock);
    }

    final next = <InventoryItem>[];
    for (final item in _items) {
      if (item.itemId != itemId) {
        next.add(item);
        continue;
      }
      final remaining = item.quantity - quantity;
      if (remaining > 0) {
        final sortedHours = [...item.acquiredHours]..sort();
        final nextHours = sortedHours.length > quantity
            ? sortedHours.sublist(quantity)
            : List<int>.filled(remaining, GameRules.initialHour);
        next.add(item.copyWith(quantity: remaining, acquiredHours: nextHours));
      }
    }
    _items = next;
    await _persist();
    _controller.add(getInventory());
  }

  @override
  Future<void> removeExpiredItems(int currentHour) async {
    final next = <InventoryItem>[];
    var changed = false;

    for (final item in _items) {
      if (item.itemId != GameRules.itemIdBiskuit) {
        next.add(item);
        continue;
      }
      final validHours =
          item.acquiredHours
              .where((h) => currentHour - h < GameRules.biskuitExpiryHours)
              .toList()
            ..sort();
      if (validHours.length != item.acquiredHours.length) {
        changed = true;
      }
      if (validHours.isNotEmpty) {
        next.add(
          item.copyWith(quantity: validHours.length, acquiredHours: validHours),
        );
      }
    }

    if (changed) {
      _items = next;
      await _persist();
      _controller.add(getInventory());
    }
  }
}
