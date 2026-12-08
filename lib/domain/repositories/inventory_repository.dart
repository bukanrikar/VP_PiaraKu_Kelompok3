import '../models/inventory_item.dart';
import '../models/shop_item.dart';

abstract class InventoryRepository {
  List<InventoryItem> get items;
  int get totalCount;
  int countOf(String itemId);
  bool get hasBola;

  Future<void> addItem(
    ShopItem item,
    int quantity, {
    required int acquiredHour,
  });

  Future<void> removeOneFifo(String itemId);
  Future<int> removeExpiredBiscuits(int currentHour);

  void addListener(void Function() listener);
  void removeListener(void Function() listener);
}
