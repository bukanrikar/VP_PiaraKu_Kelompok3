import '../constants/game_rules.dart';

class InventoryItem {
  final String itemId;
  final String name;
  final int price;
  final String type;
  final int? hunger;
  final int quantity;
  final int acquiredHour;

  const InventoryItem({
    required this.itemId,
    required this.name,
    required this.price,
    required this.type,
    this.hunger,
    required this.quantity,
    required this.acquiredHour,
  });

  int get sellPrice => price ~/ 2;

  bool isExpiredAt(int currentHour) {
    if (itemId != 'biskuit') return false;
    return (currentHour - acquiredHour) >= GameRules.biscuitExpiryHours;
  }

  InventoryItem copyWith({
    String? itemId,
    String? name,
    int? price,
    String? type,
    int? hunger,
    int? quantity,
    int? acquiredHour,
  }) {
    return InventoryItem(
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      price: price ?? this.price,
      type: type ?? this.type,
      hunger: hunger ?? this.hunger,
      quantity: quantity ?? this.quantity,
      acquiredHour: acquiredHour ?? this.acquiredHour,
    );
  }

  Map<String, dynamic> toJson() => {
    'itemId': itemId,
    'name': name,
    'price': price,
    'type': type,
    'hunger': hunger,
    'quantity': quantity,
    'acquiredHour': acquiredHour,
  };

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      itemId: json['itemId'] as String,
      name: json['name'] as String,
      price: json['price'] as int,
      type: json['type'] as String,
      hunger: json['hunger'] as int?,
      quantity: json['quantity'] as int,
      acquiredHour: json['acquiredHour'] as int,
    );
  }
}
