import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/inventory_item.dart';
import '../../../domain/models/shop_item.dart';
import '../viewmodels/shop_ui_state.dart';
import '../viewmodels/shop_view_model.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.viewModel});

  final ShopViewModel viewModel;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final Map<String, int> _quantities = {};

  @override
  void initState() {
    super.initState();
    if (widget.viewModel.state.catalog.isEmpty) {
      widget.viewModel.loadCatalog();
    }
  }

  int _qtyFor(String itemId) => _quantities[itemId] ?? 1;

  void _changeQty(String itemId, int delta) {
    if (itemId == GameRules.itemIdBola) return;
    final current = _qtyFor(itemId);
    final next = (current + delta).clamp(
      GameRules.minBuyQuantity,
      GameRules.maxBuyQuantity,
    );
    setState(() {
      _quantities[itemId] = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;

          return Scaffold(
            appBar: AppBar(
              title: const Text('Toko & Tas'),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    child: Text(
                      'Koin: ${state.coins} | Tas: ${state.totalInventoryCount}/${GameRules.maxInventoryCapacity}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(icon: Icon(Icons.store), text: 'Katalog Toko'),
                  Tab(icon: Icon(Icons.backpack), text: 'Tas & Jual'),
                ],
              ),
            ),
            body: Column(
              children: [
                if (state.errorMessage != null)
                  _StatusBanner(
                    message: state.errorMessage!,
                    isError: true,
                    onClose: widget.viewModel.clearMessages,
                  ),
                if (state.successMessage != null)
                  _StatusBanner(
                    message: state.successMessage!,
                    isError: false,
                    onClose: widget.viewModel.clearMessages,
                  ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildCatalogTab(state),
                      _buildInventoryTab(state),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCatalogTab(ShopUiState state) {
    if (state.isLoadingCatalog) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.catalog.isEmpty) {
      return Center(
        child: ElevatedButton.icon(
          onPressed: widget.viewModel.loadCatalog,
          icon: const Icon(Icons.refresh),
          label: const Text('Muat Ulang Katalog'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: widget.viewModel.loadCatalog,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: state.catalog.length,
        itemBuilder: (context, index) {
          final ShopItem item = state.catalog[index];
          final bool isBola = item.id == GameRules.itemIdBola;
          final bool bolaOwned = isBola && state.hasBola;
          final int qty = isBola ? 1 : _qtyFor(item.id);
          final int totalPrice = item.price * qty;

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Harga: ${item.price} koin • ${item.effectDescription}',
                        ),
                      ],
                    ),
                  ),
                  if (!isBola) ...[
                    IconButton(
                      onPressed:
                          state.isProcessing || qty <= GameRules.minBuyQuantity
                          ? null
                          : () => _changeQty(item.id, -1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$qty',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed:
                          state.isProcessing || qty >= GameRules.maxBuyQuantity
                          ? null
                          : () => _changeQty(item.id, 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: state.isProcessing || bolaOwned
                        ? null
                        : () => widget.viewModel.buyItem(item, qty),
                    child: Text(bolaOwned ? 'Dimiliki' : 'Beli ($totalPrice)'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInventoryTab(ShopUiState state) {
    if (state.inventory.isEmpty) {
      return const Center(
        child: Text('Tas masih kosong. Beli barang di Katalog Toko!'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: state.inventory.length,
      itemBuilder: (context, index) {
        final InventoryItem item = state.inventory[index];
        final bool isBiskuit = item.itemId == GameRules.itemIdBiskuit;
        final int oldestHour = item.acquiredHours.isNotEmpty
            ? item.acquiredHours.first
            : GameRules.initialHour;
        final int ageHours = state.currentHour - oldestHour;
        final bool oldestExpired =
            isBiskuit && ageHours >= GameRules.biskuitExpiryHours;
        final int remainingHours = (GameRules.biskuitExpiryHours - ageHours)
            .clamp(0, 48);

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text('${item.name} (×${item.quantity})'),
            subtitle: Text(
              isBiskuit
                  ? (oldestExpired
                        ? 'Unit tertua: Basi (lewat 48 jam)'
                        : 'FIFO tertua jam ke-$oldestHour • Sisa segar: $remainingHours jam')
                  : 'Harga jual satuan: +${item.sellPrice} koin',
            ),
            trailing: ElevatedButton(
              onPressed: state.isProcessing || oldestExpired
                  ? null
                  : () => widget.viewModel.sellItem(
                      item.itemId,
                      itemName: item.name,
                      sellPrice: item.sellPrice,
                    ),
              child: Text(oldestExpired ? 'Basi' : 'Jual (+${item.sellPrice})'),
            ),
          ),
        );
      },
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isError,
    required this.onClose,
  });

  final String message;
  final bool isError;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: isError ? Colors.red.shade100 : Colors.green.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: isError ? Colors.red.shade800 : Colors.green.shade800,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isError ? Colors.red.shade900 : Colors.green.shade900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }
}
