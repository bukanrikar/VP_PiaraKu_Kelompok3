import '../../domain/models/shop_item.dart';
import '../../domain/repositories/shop_repository.dart';
import '../services/shop_service.dart';

class ShopRepositoryImpl implements ShopRepository {
  ShopRepositoryImpl(this._shopService);

  final ShopService _shopService;

  @override
  Future<List<ShopItem>> fetchCatalog() async {
    final rawCatalog = await _shopService.fetchCatalog();
    return rawCatalog.map((item) {
      return ShopItem(
        id: item['id'] as String,
        name: item['name'] as String,
        price: item['price'] as int,
        type: item['type'] as String,
        hunger: item['hunger'] as int?,
      );
    }).toList();
  }

  @override
  Future<void> purchase(String itemId, int quantity) {
    return _shopService.purchase(itemId, quantity);
  }
}
