import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/inventory_item.dart';
import '../../domain/models/shop_item.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../services/storage_service.dart';

class InventoryRepositoryImpl extends ChangeNotifier
    implements InventoryRepository {
  InventoryRepositoryImpl(this._storageService) {
    if (!_storageService.isInventoryInitialized) {
      _items.add(
        const InventoryItem(
          itemId: 'biskuit',
          name: 'Biskuit',
          price: 10,
          type: 'food',
          hunger: 15,
          quantity: GameRules.initialBiscuitCount,
          acquiredHour: GameRules.initialHour,
        ),
      );
      _storageService.saveInventory(_items.map((e) => e.toJson()).toList());
      _storageService.setInventoryInitialized();
    } else {
      final saved = _storageService.loadInventory();
      _items.addAll(saved.map(InventoryItem.fromJson));
      _sortFifo();
    }
  }

  final StorageService _storageService;
  final List<InventoryItem> _items = [];

  void _sortFifo() {
    _items.sort((a, b) => a.acquiredHour.compareTo(b.acquiredHour));
  }

  Future<void> _persistAndNotify() async {
    await _storageService.saveInventory(_items.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  @override
  List<InventoryItem> get items => List.unmodifiable(_items);

  @override
  int get totalCount => _items.fold(0, (sum, item) => sum + item.quantity);

  @override
  int countOf(String itemId) => _items
      .where((item) => item.itemId == itemId)
      .fold(0, (sum, item) => sum + item.quantity);

  @override
  bool get hasBola => countOf('bola') >= GameRules.maxBolaOwned;

  @override
  Future<void> addItem(
    ShopItem item,
    int quantity, {
    required int acquiredHour,
  }) async {
    if (totalCount + quantity > GameRules.maxInventoryCapacity) {
      throw StateError(GameRules.errInventoryFull);
    }
    if (item.id == 'bola' &&
        countOf('bola') + quantity > GameRules.maxBolaOwned) {
      throw StateError(GameRules.errMaxBola);
    }

    _items.add(
      InventoryItem(
        itemId: item.id,
        name: item.name,
        price: item.price,
        type: item.type,
        hunger: item.hunger,
        quantity: quantity,
        acquiredHour: acquiredHour,
      ),
    );
    _sortFifo();
    await _persistAndNotify();
  }

  @override
  Future<void> removeOneFifo(String itemId) async {
    final index = _items.indexWhere((item) => item.itemId == itemId);
    if (index == -1) {
      throw StateError('Item $itemId tidak ditemukan di tas');
    }

    final target = _items[index];
    if (target.quantity > 1) {
      _items[index] = target.copyWith(quantity: target.quantity - 1);
    } else {
      _items.removeAt(index);
    }
    await _persistAndNotify();
  }

  @override
  Future<int> removeExpiredBiscuits(int currentHour) async {
    int removedCount = 0;
    _items.removeWhere((item) {
      if (item.isExpiredAt(currentHour)) {
        removedCount += item.quantity;
        return true;
      }
      return false;
    });

    if (removedCount > 0) {
      await _persistAndNotify();
    }
    return removedCount;
  }
}
