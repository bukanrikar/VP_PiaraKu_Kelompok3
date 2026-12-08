class GameRules {
  GameRules._();

  static const int initialHour = 0;
  static const int initialCoins = 100;
  static const int initialBiscuitCount = 2;

  static const int maxInventoryCapacity = 10;
  static const int minBuyQuantity = 1;
  static const int maxBuyQuantity = 5;
  static const int maxBolaOwned = 1;

  static const int biscuitExpiryHours = 48;
  static const int hoursPerDay = 24;
  static const int baseAllowance = 20;
  static const int allowanceStreakBonus = 5;
  static const int maxAllowanceStreakBonus = 25;

  static const String errShopUnavailable = 'Toko tidak bisa dibuka, coba lagi';
  static const String errShopBusy = 'Toko sedang sibuk, coba lagi';
  static const String errMaxBola = 'Bola maksimal 1';
  static const String errInsufficientCoins = 'Koin tidak cukup';
  static const String errInventoryFull = 'Tas penuh';

  static String txBuyItem(String itemName, int quantity) =>
      'Beli $itemName ×$quantity';
  static String txSellItem(String itemName) => 'Jual $itemName';
  static const String txAllowance = 'Uang saku';
}
