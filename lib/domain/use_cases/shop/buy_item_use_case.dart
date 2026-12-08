import '../../constants/game_rules.dart';
import '../../models/shop_item.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/shop_repository.dart';
import '../../repositories/wallet_repository.dart';

class BuyItemUseCase {
  BuyItemUseCase({
    required ShopRepository shopRepository,
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
    AchievementEvaluator? achievementEvaluator,
  }) : _shopRepository = shopRepository,
       _inventoryRepository = inventoryRepository,
       _walletRepository = walletRepository,
       _achievementEvaluator = achievementEvaluator;

  final ShopRepository _shopRepository;
  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;
  final AchievementEvaluator? _achievementEvaluator;

  Future<void> execute(
    ShopItem item,
    int quantity, {
    required int currentHour,
  }) async {
    if (quantity < GameRules.minBuyQuantity ||
        quantity > GameRules.maxBuyQuantity) {
      throw ArgumentError('Jumlah pembelian harus 1-5.');
    }

    if (item.id == GameRules.itemIdBola &&
        (quantity > GameRules.maxBolaOwned ||
            _inventoryRepository.hasItem(GameRules.itemIdBola))) {
      throw StateError(GameRules.msgMaxBola);
    }

    if (_inventoryRepository.totalItemCount + quantity >
        GameRules.maxInventoryCapacity) {
      throw StateError(GameRules.msgInventoryFull);
    }

    final totalCost = item.price * quantity;
    if (_walletRepository.balance < totalCost) {
      throw StateError(GameRules.msgInsufficientCoins);
    }

    await _shopRepository.purchase(item.id, quantity);
    await _walletRepository.addTransaction(
      hour: currentHour,
      amount: -totalCost,
      description: GameRules.txBuy(item.name, quantity),
    );
    await _inventoryRepository.addItem(item, quantity, currentHour);
    await _achievementEvaluator?.onBalanceChanged();
  }
}
