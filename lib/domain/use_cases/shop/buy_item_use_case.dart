import '../../constants/game_rules.dart';
import '../../models/shop_item.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/shop_repository.dart';
import '../../repositories/wallet_repository.dart';

class BuyItemUseCase {
  BuyItemUseCase({
    required ShopRepository shopRepository,
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
  }) : _shopRepository = shopRepository,
       _inventoryRepository = inventoryRepository,
       _walletRepository = walletRepository;

  final ShopRepository _shopRepository;
  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;

  Future<void> execute(
    ShopItem item,
    int quantity, {
    required int currentHour,
  }) async {
    if (quantity < GameRules.minBuyQuantity ||
        quantity > GameRules.maxBuyQuantity) {
      throw ArgumentError('Jumlah beli harus 1 sampai 5');
    }

    if (item.id == 'bola' &&
        (_inventoryRepository.hasBola || quantity > GameRules.maxBolaOwned)) {
      throw StateError(GameRules.errMaxBola);
    }

    final totalCost = item.price * quantity;
    if (_walletRepository.balance < totalCost) {
      throw StateError(GameRules.errInsufficientCoins);
    }

    if (_inventoryRepository.totalCount + quantity >
        GameRules.maxInventoryCapacity) {
      throw StateError(GameRules.errInventoryFull);
    }

    await _shopRepository.purchase(item.id, quantity);

    await _walletRepository.addTransaction(
      hour: currentHour,
      amount: -totalCost,
      description: GameRules.txBuyItem(item.name, quantity),
    );

    await _inventoryRepository.addItem(
      item,
      quantity,
      acquiredHour: currentHour,
    );
  }
}
