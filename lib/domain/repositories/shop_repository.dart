import '../models/shop_item.dart';

/// Inter-module contract for the shop catalog and purchases (NFR-ARS-06).
/// Implemented by Member 2 (`ShopRepositoryImpl`).
abstract class ShopRepository {
  Future<List<ShopItem>> fetchCatalog();
  Future<void> purchase(String itemId, int quantity);
}
