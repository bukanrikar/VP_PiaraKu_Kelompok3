import '../../constants/game_rules.dart';
import '../../models/inventory_item.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/wallet_repository.dart';

class SellItemUseCase {
  SellItemUseCase({
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
  }) : _inventoryRepository = inventoryRepository,
       _walletRepository = walletRepository;

  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;

  Future<void> execute(InventoryItem item, {required int currentHour}) async {
    if (_inventoryRepository.countOf(item.itemId) <= 0) {
      throw StateError('Barang tidak ada di tas');
    }

    if (item.isExpiredAt(currentHour)) {
      throw StateError('Biskuit sudah basi dan tidak bisa dijual');
    }

    await _inventoryRepository.removeOneFifo(item.itemId);

    await _walletRepository.addTransaction(
      hour: currentHour,
      amount: item.sellPrice,
      description: GameRules.txSellItem(item.name),
    );
  }
}
