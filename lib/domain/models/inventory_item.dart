import '../constants/game_rules.dart';
import 'shop_item.dart';

/// Immutable inventory stack entity (NFR-ARS-11).
/// [acquiredHours] records the entry hour of each unit (FIFO) to support TW-05.
class InventoryItem {
  InventoryItem({
    required this.itemId,
    required this.name,
    required this.type,
    required this.price,
    required this.quantity,
    List<int>? acquiredHours,
  }) : acquiredHours = List.unmodifiable(
          acquiredHours ?? List<int>.filled(quantity, GameRules.initialHour),
        );

  final String itemId;
  final String name;
  final ShopItemType type;
  final int price;
  final int quantity;
  final List<int> acquiredHours;

  bool get isToy => type == ShopItemType.toy;
  bool get isUsableForFeed => !isToy;
  int get sellPrice => (price * GameRules.sellRefundRatio).floor();

  InventoryItem copyWith({
    String? itemId,
    String? name,
    ShopItemType? type,
    int? price,
    int? quantity,
    List<int>? acquiredHours,
  }) {
    final nextQty = quantity ?? this.quantity;
    return InventoryItem(
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      type: type ?? this.type,
      price: price ?? this.price,
      quantity: nextQty,
      acquiredHours: acquiredHours ?? this.acquiredHours,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemId': itemId,
      'name': name,
      'type': type.value,
      'price': price,
      'quantity': quantity,
      'acquiredHours': acquiredHours,
    };
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] as num).toInt();
    final hoursRaw = json['acquiredHours'] as List<dynamic>?;
    final hours = hoursRaw?.map((e) => (e as num).toInt()).toList();
    return InventoryItem(
      itemId: json['itemId'] as String,
      name: json['name'] as String,
      type: ShopItemType.fromString(json['type'] as String),
      price: (json['price'] as num).toInt(),
      quantity: qty,
      acquiredHours: hours,
    );
  }
}
