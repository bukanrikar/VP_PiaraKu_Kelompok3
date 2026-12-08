import 'package:flutter/foundation.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/inventory_item.dart';
import '../../../domain/models/shop_item.dart';
import '../../../domain/repositories/inventory_repository.dart';
import '../../../domain/repositories/shop_repository.dart';
import '../../../domain/repositories/wallet_repository.dart';
import '../../../domain/use_cases/shop/buy_item_use_case.dart';
import '../../../domain/use_cases/shop/sell_item_use_case.dart';
import 'shop_ui_state.dart';

class ShopViewModel extends ChangeNotifier {
  ShopViewModel({
    required ShopRepository shopRepository,
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
    required BuyItemUseCase buyItemUseCase,
    required SellItemUseCase sellItemUseCase,
    int initialHour = GameRules.initialHour,
  }) : _shopRepository = shopRepository,
       _inventoryRepository = inventoryRepository,
       _walletRepository = walletRepository,
       _buyItemUseCase = buyItemUseCase,
       _sellItemUseCase = sellItemUseCase,
       _state = ShopUiState(
         coins: walletRepository.balance,
         inventory: inventoryRepository.items,
         totalInventoryCount: inventoryRepository.totalCount,
         hasBola: inventoryRepository.hasBola,
         currentHour: initialHour,
       ) {
    _walletRepository.addListener(_syncFromRepositories);
    _inventoryRepository.addListener(_syncFromRepositories);
  }

  final ShopRepository _shopRepository;
  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;
  final BuyItemUseCase _buyItemUseCase;
  final SellItemUseCase _sellItemUseCase;

  ShopUiState _state;
  ShopUiState get state => _state;

  void _syncFromRepositories() {
    _state = _state.copyWith(
      coins: _walletRepository.balance,
      inventory: _inventoryRepository.items,
      totalInventoryCount: _inventoryRepository.totalCount,
      hasBola: _inventoryRepository.hasBola,
    );
    notifyListeners();
  }

  void syncCurrentHour(int hour) {
    if (_state.currentHour == hour) return;
    _state = _state.copyWith(currentHour: hour);
    notifyListeners();
  }

  void clearMessages() {
    if (_state.errorMessage == null && _state.successMessage == null) return;
    _state = _state.copyWith(clearError: true, clearSuccess: true);
    notifyListeners();
  }

  String _mapError(Object error) {
    final raw = error.toString();
    if (raw.contains('shop_unavailable')) {
      return GameRules.errShopUnavailable;
    }
    if (raw.contains('shop_busy')) {
      return GameRules.errShopBusy;
    }
    return raw
        .replaceFirst('Bad state: ', '')
        .replaceFirst('Invalid argument(s): ', '')
        .replaceFirst('Exception: ', '');
  }

  Future<void> loadCatalog() async {
    if (_state.isLoadingCatalog) return;
    _state = _state.copyWith(isLoadingCatalog: true, clearError: true);
    notifyListeners();

    try {
      final items = await _shopRepository.fetchCatalog();
      _state = _state.copyWith(isLoadingCatalog: false, catalog: items);
    } catch (e) {
      _state = _state.copyWith(
        isLoadingCatalog: false,
        errorMessage: _mapError(e),
      );
    }
    notifyListeners();
  }

  Future<void> buyItem(ShopItem item, int quantity, {int? hour}) async {
    if (_state.isProcessing) return;
    final activeHour = hour ?? _state.currentHour;

    _state = _state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
    );
    notifyListeners();

    try {
      await _buyItemUseCase.execute(item, quantity, currentHour: activeHour);
      _state = _state.copyWith(
        isProcessing: false,
        successMessage: 'Berhasil membeli ${item.name} ×$quantity',
      );
    } catch (e) {
      _state = _state.copyWith(isProcessing: false, errorMessage: _mapError(e));
    }
    notifyListeners();
  }

  Future<void> sellItem(InventoryItem item, {int? hour}) async {
    if (_state.isProcessing) return;
    final activeHour = hour ?? _state.currentHour;

    _state = _state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
    );
    notifyListeners();

    try {
      await _sellItemUseCase.execute(item, currentHour: activeHour);
      _state = _state.copyWith(
        isProcessing: false,
        successMessage:
            'Berhasil menjual ${item.name} (+${item.sellPrice} koin)',
      );
    } catch (e) {
      _state = _state.copyWith(isProcessing: false, errorMessage: _mapError(e));
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _walletRepository.removeListener(_syncFromRepositories);
    _inventoryRepository.removeListener(_syncFromRepositories);
    super.dispose();
  }
}
