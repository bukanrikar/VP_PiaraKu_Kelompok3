import '../models/shop_item.dart';

abstract class ShopRepository {
  Future<List<ShopItem>> fetchCatalog();
  Future<void> purchase(String itemId, int quantity);
}
