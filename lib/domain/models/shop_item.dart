class ShopItem {
  final String id;
  final String name;
  final int price;
  final String type;
  final int? hunger;

  const ShopItem({
    required this.id,
    required this.name,
    required this.price,
    required this.type,
    this.hunger,
  });

  int get sellPrice => price ~/ 2;

  ShopItem copyWith({
    String? id,
    String? name,
    int? price,
    String? type,
    int? hunger,
  }) {
    return ShopItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      type: type ?? this.type,
      hunger: hunger ?? this.hunger,
    );
  }
}
