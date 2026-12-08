import '../../domain/models/shop_item.dart';
import '../../domain/repositories/shop_repository.dart';
import '../services/shop_service.dart';

class ShopRepositoryImpl implements ShopRepository {
  ShopRepositoryImpl([ShopService? shopService])
    : _shopService = shopService ?? ShopService();

  final ShopService _shopService;

  @override
  Future<List<ShopItem>> fetchCatalog() async {
    final rawCatalog = await _shopService.fetchCatalog();
    return rawCatalog.map(ShopItem.fromServiceMap).toList();
  }

  @override
  Future<void> purchase(String itemId, int quantity) {
    return _shopService.purchase(itemId, quantity);
  }
}
