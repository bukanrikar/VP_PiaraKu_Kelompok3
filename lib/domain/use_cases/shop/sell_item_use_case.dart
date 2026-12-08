import '../../constants/game_rules.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/wallet_repository.dart';

class SellItemUseCase {
  SellItemUseCase({
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
    AchievementEvaluator? achievementEvaluator,
  }) : _inventoryRepository = inventoryRepository,
       _walletRepository = walletRepository,
       _achievementEvaluator = achievementEvaluator;

  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;
  final AchievementEvaluator? _achievementEvaluator;

  Future<void> execute(String itemId, {required int currentHour}) async {
    final item = _inventoryRepository.getItem(itemId);
    if (item == null || item.quantity <= 0) {
      throw StateError(GameRules.msgOutOfStock);
    }

    if (item.itemId == GameRules.itemIdBiskuit &&
        item.acquiredHours.isNotEmpty) {
      final oldestHour = item.acquiredHours.first;
      if (currentHour - oldestHour >= GameRules.biskuitExpiryHours) {
        throw StateError(
          'Biskuit sudah basi (lewat 48 jam) dan tidak bisa dijual',
        );
      }
    }

    final refund = item.sellPrice;
    await _inventoryRepository.consumeItem(itemId, quantity: 1);
    await _walletRepository.addTransaction(
      hour: currentHour,
      amount: refund,
      description: GameRules.txSell(item.name),
    );
    await _achievementEvaluator?.onBalanceChanged();
  }
}
