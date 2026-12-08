import 'dart:async';

import '../models/inventory_item.dart';
import '../models/shop_item.dart';

/// Inter-module contract owning player inventory (NFR-ARS-06, NFR-ARS-07).
/// Implemented by Member 2 (`InventoryRepositoryImpl`).
abstract class InventoryRepository {
  Future<void> init();

  Stream<List<InventoryItem>> watchInventory();
  List<InventoryItem> getInventory();

  int get totalItemCount;
  bool hasItem(String itemId);
  InventoryItem? getItem(String itemId);

  Future<void> addItem(ShopItem item, int quantity, int acquiredAtHour);
  Future<void> consumeItem(String itemId, {int quantity = 1});

  /// TW-05: Removes Biskuit units whose age >= [GameRules.biskuitExpiryHours].
  Future<void> removeExpiredItems(int currentHour);
}
