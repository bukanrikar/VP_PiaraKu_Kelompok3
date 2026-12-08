import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/inventory_item.dart';
import '../../../domain/models/shop_item.dart';

class ShopUiState {
  final bool isLoadingCatalog;
  final bool isProcessing;
  final List<ShopItem> catalog;
  final List<InventoryItem> inventory;
  final int coins;
  final int totalInventoryCount;
  final bool hasBola;
  final int currentHour;
  final String? errorMessage;
  final String? successMessage;

  const ShopUiState({
    this.isLoadingCatalog = false,
    this.isProcessing = false,
    this.catalog = const [],
    this.inventory = const [],
    this.coins = GameRules.initialCoins,
    this.totalInventoryCount = 0,
    this.hasBola = false,
    this.currentHour = GameRules.initialHour,
    this.errorMessage,
    this.successMessage,
  });

  ShopUiState copyWith({
    bool? isLoadingCatalog,
    bool? isProcessing,
    List<ShopItem>? catalog,
    List<InventoryItem>? inventory,
    int? coins,
    int? totalInventoryCount,
    bool? hasBola,
    int? currentHour,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return ShopUiState(
      isLoadingCatalog: isLoadingCatalog ?? this.isLoadingCatalog,
      isProcessing: isProcessing ?? this.isProcessing,
      catalog: catalog ?? this.catalog,
      inventory: inventory ?? this.inventory,
      coins: coins ?? this.coins,
      totalInventoryCount: totalInventoryCount ?? this.totalInventoryCount,
      hasBola: hasBola ?? this.hasBola,
      currentHour: currentHour ?? this.currentHour,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}
