import '../../constants/game_rules.dart';
import '../../models/pet.dart';
import '../../models/shop_item.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/pet_repository.dart';
import 'pet_action_result.dart';

/// Feeds a selected pet with an item from inventory (FR-PET-02, FR-PET-05,
/// FR-PET-06, FR-PCP-02).
class FeedPetUseCase {
  FeedPetUseCase({
    required this._petRepository,
    required this._inventoryRepository,
    required this._gameClockRepository,
    required this._achievementEvaluator,
  });

  final PetRepository _petRepository;
  final InventoryRepository _inventoryRepository;
  final GameClockRepository _gameClockRepository;
  final AchievementEvaluator _achievementEvaluator;

  Future<PetActionResult> execute({
    required Pet pet,
    required String itemId,
  }) async {
    if (pet.isOnExpedition) {
      return const PetActionResult.rejected(GameRules.msgOnExpedition);
    }

    // (1) Item not in inventory -> "Barang habis"
    final item = _inventoryRepository.getItem(itemId);
    if (item == null || item.quantity <= 0) {
      return const PetActionResult.rejected(GameRules.msgOutOfStock);
    }

    // (2) Sakit and item is not Obat -> "Sedang sakit, beri Obat dulu"
    final wasSick = pet.status == PetStatus.sakit;
    if (wasSick && item.type != ShopItemType.medicine) {
      return const PetActionResult.rejected(GameRules.msgSickNeedMedicine);
    }

    // (3) Not Sakit and item is Obat -> "Tidak sedang sakit"
    if (!wasSick && item.type == ShopItemType.medicine) {
      return const PetActionResult.rejected(GameRules.msgNotSick);
    }

    // (4) Item is food and Hunger < 10 -> "Masih kenyang"
    if (item.type == ShopItemType.food &&
        pet.hunger < GameRules.feedFoodMaxHunger) {
      return const PetActionResult.rejected(GameRules.msgStillFull);
    }

    // (5) Item is Vitamin and pet already had Vitamin on same day
    final currentDay = _gameClockRepository.currentDay;
    if (item.type == ShopItemType.supplement &&
        pet.lastVitaminDay == currentDay) {
      return const PetActionResult.rejected(GameRules.msgVitaminAlreadyTaken);
    }

    // Apply item effects (FR-PET-06)
    var nextHunger = pet.hunger;
    var nextHappiness = pet.happiness;
    var nextEnergy = pet.energy;
    var nextVitaminDay = pet.lastVitaminDay;

    switch (itemId) {
      case GameRules.itemIdBiskuit:
        nextHunger += GameRules.biskuitHungerDelta;
        break;
      case GameRules.itemIdIkan:
        nextHunger += GameRules.ikanHungerDelta;
        break;
      case GameRules.itemIdObat:
        nextHunger += GameRules.obatHungerDelta;
        nextHappiness += GameRules.obatHappinessDelta;
        break;
      case GameRules.itemIdVitamin:
        nextEnergy += GameRules.vitaminEnergyDelta;
        nextVitaminDay = currentDay;
        break;
      default:
        return const PetActionResult.rejected(GameRules.msgOutOfStock);
    }

    var updatedPet = pet.copyWith(
      hunger: nextHunger,
      happiness: nextHappiness,
      energy: nextEnergy,
      carePoints: pet.carePoints + GameRules.feedCarePointsGain,
      lastVitaminDay: nextVitaminDay,
    );

    if (updatedPet.status != PetStatus.sakit) {
      updatedPet = updatedPet.copyWith(consecutiveSickHours: 0);
    }

    await _inventoryRepository.consumeItem(itemId, quantity: 1);
    await _petRepository.updatePet(updatedPet);

    final gaveMedicineToSickPet = wasSick &&
        item.type == ShopItemType.medicine &&
        updatedPet.status != PetStatus.sakit;

    await _achievementEvaluator.onPetFed(
      updatedPet: updatedPet,
      gaveMedicineToSickPet: gaveMedicineToSickPet,
    );

    return const PetActionResult.success();
  }
}
