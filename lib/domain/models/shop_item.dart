import '../constants/game_rules.dart';

enum ShopItemType {
  food('food'),
  medicine('medicine'),
  supplement('supplement'),
  toy('toy');

  const ShopItemType(this.value);
  final String value;

  static ShopItemType fromString(String raw) {
    return ShopItemType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => ShopItemType.food,
    );
  }
}

/// Immutable shop catalog item entity (NFR-ARS-11).
class ShopItem {
  const ShopItem({
    required this.id,
    required this.name,
    required this.price,
    required this.type,
    this.hungerRestore = 0,
    this.happinessRestore = 0,
    this.energyRestore = 0,
  });

  final String id;
  final String name;
  final int price;
  final ShopItemType type;
  final int hungerRestore;
  final int happinessRestore;
  final int energyRestore;

  int get sellPrice => (price * GameRules.sellRefundRatio).floor();

  String get effectDescription {
    switch (id) {
      case GameRules.itemIdBiskuit:
        return 'Lapar -15';
      case GameRules.itemIdIkan:
        return 'Lapar -35';
      case GameRules.itemIdObat:
        return 'Lapar -30, Senang +30 (khusus Sakit)';
      case GameRules.itemIdVitamin:
        return 'Energi +40 (1x per hari per peliharaan)';
      case GameRules.itemIdBola:
        return 'Main +25 Senang (permanen, maks 1)';
      default:
        return name;
    }
  }

  ShopItem copyWith({
    String? id,
    String? name,
    int? price,
    ShopItemType? type,
    int? hungerRestore,
    int? happinessRestore,
    int? energyRestore,
  }) {
    return ShopItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      type: type ?? this.type,
      hungerRestore: hungerRestore ?? this.hungerRestore,
      happinessRestore: happinessRestore ?? this.happinessRestore,
      energyRestore: energyRestore ?? this.energyRestore,
    );
  }

  factory ShopItem.fromServiceMap(Map<String, dynamic> map) {
    final id = map['id'] as String;
    final type = ShopItemType.fromString(map['type'] as String);
    return ShopItem(
      id: id,
      name: map['name'] as String,
      price: (map['price'] as num).toInt(),
      type: type,
      hungerRestore: (map['hunger'] as num?)?.toInt() ??
          (id == GameRules.itemIdObat ? -GameRules.obatHungerDelta : 0),
      happinessRestore:
          id == GameRules.itemIdObat ? GameRules.obatHappinessDelta : 0,
      energyRestore:
          id == GameRules.itemIdVitamin ? GameRules.vitaminEnergyDelta : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'type': type.value,
      'hungerRestore': hungerRestore,
      'happinessRestore': happinessRestore,
      'energyRestore': energyRestore,
    };
  }

  factory ShopItem.fromJson(Map<String, dynamic> json) {
    return ShopItem(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      type: ShopItemType.fromString(json['type'] as String),
      hungerRestore: (json['hungerRestore'] as num?)?.toInt() ?? 0,
      happinessRestore: (json['happinessRestore'] as num?)?.toInt() ?? 0,
      energyRestore: (json['energyRestore'] as num?)?.toInt() ?? 0,
    );
  }

  /// Catalog fallback definition by known item ID (e.g. for expedition rewards).
  static ShopItem? knownById(String itemId) {
    switch (itemId) {
      case GameRules.itemIdBiskuit:
        return const ShopItem(
          id: GameRules.itemIdBiskuit,
          name: GameRules.itemNameBiskuit,
          price: GameRules.priceBiskuit,
          type: ShopItemType.food,
          hungerRestore: -GameRules.biskuitHungerDelta,
        );
      case GameRules.itemIdIkan:
        return const ShopItem(
          id: GameRules.itemIdIkan,
          name: GameRules.itemNameIkan,
          price: GameRules.priceIkan,
          type: ShopItemType.food,
          hungerRestore: -GameRules.ikanHungerDelta,
        );
      case GameRules.itemIdObat:
        return const ShopItem(
          id: GameRules.itemIdObat,
          name: GameRules.itemNameObat,
          price: GameRules.priceObat,
          type: ShopItemType.medicine,
          hungerRestore: -GameRules.obatHungerDelta,
          happinessRestore: GameRules.obatHappinessDelta,
        );
      case GameRules.itemIdVitamin:
        return const ShopItem(
          id: GameRules.itemIdVitamin,
          name: GameRules.itemNameVitamin,
          price: GameRules.priceVitamin,
          type: ShopItemType.supplement,
          energyRestore: GameRules.vitaminEnergyDelta,
        );
      case GameRules.itemIdBola:
        return const ShopItem(
          id: GameRules.itemIdBola,
          name: GameRules.itemNameBola,
          price: GameRules.priceBola,
          type: ShopItemType.toy,
        );
      default:
        return null;
    }
  }
}
