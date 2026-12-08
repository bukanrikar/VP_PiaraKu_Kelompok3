import 'package:flutter/material.dart';

import '../../../domain/models/inventory_item.dart';

/// Dialog allowing the player to choose an inventory item to feed a pet (UI-02).
class FeedItemDialog extends StatelessWidget {
  const FeedItemDialog({
    super.key,
    required this.items,
  });

  final List<InventoryItem> items;

  static Future<String?> show(
    BuildContext context, {
    required List<InventoryItem> items,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => FeedItemDialog(items: items),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pilih Item dari Tas'),
      content: SizedBox(
        width: double.maxFinite,
        child: items.isEmpty
            ? const Text(
                'Tas tidak memiliki makanan, obat, atau vitamin. Beli di Toko terlebih dahulu.',
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return ListTile(
                    leading: Icon(_iconForType(item)),
                    title: Text('${item.name} (×${item.quantity})'),
                    subtitle: Text(_subtitleForItem(item)),
                    onTap: () => Navigator.of(context).pop(item.itemId),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
      ],
    );
  }

  IconData _iconForType(InventoryItem item) {
    switch (item.itemId) {
      case 'obat':
        return Icons.medication_rounded;
      case 'vitamin':
        return Icons.science_rounded;
      default:
        return Icons.cookie_rounded;
    }
  }

  String _subtitleForItem(InventoryItem item) {
    switch (item.itemId) {
      case 'biskuit':
        return 'Lapar -15';
      case 'ikan':
        return 'Lapar -35';
      case 'obat':
        return 'Lapar -30, Senang +30 (khusus Sakit)';
      case 'vitamin':
        return 'Energi +40 (1x per hari)';
      default:
        return '';
    }
  }
}
