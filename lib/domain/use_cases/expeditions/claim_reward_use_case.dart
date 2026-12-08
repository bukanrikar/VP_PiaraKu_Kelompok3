import '../../constants/game_rules.dart';
import '../../models/pending_reward.dart';
import '../../models/shop_item.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/expedition_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/wallet_repository.dart';

class ClaimRewardException implements Exception {
  const ClaimRewardException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class ExpeditionRewardClaimResult {
  const ExpeditionRewardClaimResult({
    required this.coins,
    required this.itemId,
    required this.itemConvertedToCoins,
  });

  final int coins;
  final String? itemId;
  final bool itemConvertedToCoins;
}

class ClaimRewardUseCase {
  ClaimRewardUseCase({
    required this._expeditionRepository,
    required this._walletRepository,
    required this._inventoryRepository,
    required this._gameClockRepository,
    required this._achievementEvaluator,
  });

  final ExpeditionRepository _expeditionRepository;
  final WalletRepository _walletRepository;
  final InventoryRepository _inventoryRepository;
  final GameClockRepository _gameClockRepository;
  final AchievementEvaluator _achievementEvaluator;
  final Map<String, Future<ExpeditionRewardClaimResult>> _claimsInProgress = {};

  Future<ExpeditionRewardClaimResult> call({required String pendingRewardId}) {
    final inProgress = _claimsInProgress[pendingRewardId];
    if (inProgress != null) return inProgress;

    final claim = _claimReward(pendingRewardId);
    _claimsInProgress[pendingRewardId] = claim;
    return claim.whenComplete(() {
      _claimsInProgress.remove(pendingRewardId);
    });
  }

  Future<ExpeditionRewardClaimResult> _claimReward(
    String pendingRewardId,
  ) async {
    final pendingReward = _findPendingReward(pendingRewardId);
    late final Map<String, dynamic> reward;
    try {
      reward = await _expeditionRepository.claimReward(pendingRewardId);
    } on Exception catch (error) {
      throw ClaimRewardException(GameRules.msgRewardFailed, cause: error);
    }

    final coins = reward['coins'];
    if (coins is! num || coins < 0) {
      throw const FormatException('Invalid expedition reward coin amount.');
    }
    final itemValue = reward['item'];
    if (itemValue != null && itemValue is! String) {
      throw const FormatException('Invalid expedition reward item.');
    }

    await _walletRepository.addTransaction(
      hour: _gameClockRepository.currentHour,
      amount: coins.toInt(),
      description: GameRules.txExpeditionReward(pendingReward.destinationName),
    );

    final itemId = itemValue as String?;
    var itemConvertedToCoins = false;
    if (itemId != null) {
      final item = ShopItem.knownById(itemId);
      if (item == null) {
        throw StateError('Unknown expedition reward item: $itemId.');
      }

      if (_inventoryRepository.totalItemCount >=
          GameRules.maxInventoryCapacity) {
        await _walletRepository.addTransaction(
          hour: _gameClockRepository.currentHour,
          amount: item.sellPrice,
          description: GameRules.txExpeditionFullBag(),
        );
        itemConvertedToCoins = true;
      } else {
        await _inventoryRepository.addItem(
          item,
          1,
          _gameClockRepository.currentHour,
        );
      }
    }

    await _achievementEvaluator.onBalanceChanged();
    await _achievementEvaluator.onExpeditionRewardClaimed();
    return ExpeditionRewardClaimResult(
      coins: coins.toInt(),
      itemId: itemId,
      itemConvertedToCoins: itemConvertedToCoins,
    );
  }

  PendingReward _findPendingReward(String pendingRewardId) {
    for (final reward in _expeditionRepository.getPendingRewards()) {
      if (reward.id == pendingRewardId) return reward;
    }
    throw StateError('Pending reward $pendingRewardId does not exist.');
  }
}
