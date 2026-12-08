import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/shop_item.dart';
import '../../../domain/repositories/game_clock_repository.dart';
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
    required GameClockRepository gameClockRepository,
    required BuyItemUseCase buyItemUseCase,
    required SellItemUseCase sellItemUseCase,
  }) : _shopRepository = shopRepository,
       _inventoryRepository = inventoryRepository,
       _walletRepository = walletRepository,
       _gameClockRepository = gameClockRepository,
       _buyItemUseCase = buyItemUseCase,
       _sellItemUseCase = sellItemUseCase,
       _state = ShopUiState(
         coins: walletRepository.balance,
         inventory: inventoryRepository.getInventory(),
         totalInventoryCount: inventoryRepository.totalItemCount,
         hasBola: inventoryRepository.hasItem(GameRules.itemIdBola),
         currentHour: gameClockRepository.currentHour,
       ) {
    _subscriptions.add(
      _walletRepository.watchBalance().listen((_) => _syncState()),
    );
    _subscriptions.add(
      _inventoryRepository.watchInventory().listen((_) => _syncState()),
    );
    _subscriptions.add(
      _gameClockRepository.watchCurrentHour().listen((_) => _syncState()),
    );
  }

  final ShopRepository _shopRepository;
  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;
  final GameClockRepository _gameClockRepository;
  final BuyItemUseCase _buyItemUseCase;
  final SellItemUseCase _sellItemUseCase;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  ShopUiState _state;
  ShopUiState get state => _state;

  void _syncState() {
    _state = _state.copyWith(
      coins: _walletRepository.balance,
      inventory: _inventoryRepository.getInventory(),
      totalInventoryCount: _inventoryRepository.totalItemCount,
      hasBola: _inventoryRepository.hasItem(GameRules.itemIdBola),
      currentHour: _gameClockRepository.currentHour,
    );
    notifyListeners();
  }

  void clearMessages() {
    if (_state.errorMessage == null && _state.successMessage == null) return;
    _state = _state.copyWith(clearError: true, clearSuccess: true);
    notifyListeners();
  }

  String _mapError(Object error) {
    if (error is InsufficientCoinsException) {
      return GameRules.msgInsufficientCoins;
    }
    final raw = error.toString();
    if (raw.contains('shop_unavailable')) {
      return GameRules.msgShopUnavailable;
    }
    if (raw.contains('shop_busy')) {
      return GameRules.msgShopBusy;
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

  Future<void> buyItem(ShopItem item, int quantity) async {
    if (_state.isProcessing) return;
    _state = _state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
    );
    notifyListeners();

    try {
      await _buyItemUseCase.execute(
        item,
        quantity,
        currentHour: _gameClockRepository.currentHour,
      );
      _syncState();
      _state = _state.copyWith(
        isProcessing: false,
        successMessage: 'Berhasil membeli ${item.name} ×$quantity',
      );
    } catch (e) {
      _state = _state.copyWith(isProcessing: false, errorMessage: _mapError(e));
    }
    notifyListeners();
  }

  Future<void> sellItem(
    String itemId, {
    required String itemName,
    required int sellPrice,
  }) async {
    if (_state.isProcessing) return;
    _state = _state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
    );
    notifyListeners();

    try {
      await _sellItemUseCase.execute(
        itemId,
        currentHour: _gameClockRepository.currentHour,
      );
      _syncState();
      _state = _state.copyWith(
        isProcessing: false,
        successMessage: 'Berhasil menjual $itemName (+$sellPrice koin)',
      );
    } catch (e) {
      _state = _state.copyWith(isProcessing: false, errorMessage: _mapError(e));
    }
    notifyListeners();
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    super.dispose();
  }
}
