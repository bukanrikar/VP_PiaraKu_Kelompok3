/// Single source of truth for all PiaraKu game numbers and Indonesian messages
/// (NFR-ARS-10). Pure Dart — no Flutter imports.
abstract final class GameRules {
  // Time & Clock
  static const int initialHour = 0;
  static const int hoursPerDay = 24;
  static const int sleepDurationHours = 3;
  static const int sickRunawayThresholdHours = 24;

  /// Converts 0-based simulated [hour] to 1-based Day number.
  /// Day n = Hour 24*(n-1) to Hour 24*n - 1 (SRS Section 1.3).
  static int dayFromHour(int hour) => (hour ~/ hoursPerDay) + 1;

  // Initial Game State (Section 3.3)
  static const int initialCoins = 100;
  static const int initialBiskuitCount = 2;
  static const int initialPetHunger = 20;
  static const int initialPetHappiness = 80;
  static const int initialPetEnergy = 80;
  static const int initialPetAge = 0;
  static const int initialPetCarePoints = 0;

  // Stat Clamping
  static const int minStat = 0;
  static const int maxStat = 100;
  static int clampStat(int value) => value.clamp(minStat, maxStat);

  // Pet Limits & Adoption
  static const int maxPets = 3;
  static const int minPetNameLength = 1;
  static const int maxPetNameLength = 12;
  static const int adoptCost = 150;

  // Derived Status Thresholds (checked top to bottom)
  static const int sickHungerThreshold = 80;
  static const int sickHappinessThreshold = 10;
  static const int hungryHungerThreshold = 50;
  static const int tiredEnergyThreshold = 20;

  // Derived Stage Thresholds & Play Coin Rewards
  static const int teenMinAgeHours = 24;
  static const int adultMinAgeHours = 72;
  static const int adultMinCarePoints = 30;
  static const int playCoinsBaby = 3;
  static const int playCoinsTeen = 5;
  static const int playCoinsAdult = 8;

  // Hourly Stat Deltas (FR-WKT-03)
  static const int hourlyAtHomeHungerDelta = 10;
  static const int hourlyAtHomeHappinessDelta = -5;
  static const int hourlyAtHomeEnergyDelta = -5;
  static const int hourlySleepingEnergyDelta = 20;
  static const int hourlySleepingHungerDelta = 5;
  static const int hourlySleepingHappinessDelta = 0;
  static const int hourlyExpeditionHungerDelta = 5;
  static const int hourlyAgeDelta = 1;

  // Pet Actions (FR-PET-03 to FR-PET-06)
  static const int playHappinessGain = 15;
  static const int playHappinessGainWithBola = 25;
  static const int playEnergyCost = 10;
  static const int playHungerGain = 5;
  static const int playCarePointsGain = 1;
  static const int playMinEnergy = 15;
  static const int sleepMaxEnergy = 90;
  static const int feedFoodMaxHunger = 10;
  static const int feedCarePointsGain = 1;

  // Shop Items & Effects (Section 3.4, FR-PET-06)
  static const String itemIdBiskuit = 'biskuit';
  static const String itemNameBiskuit = 'Biskuit';
  static const int priceBiskuit = 10;
  static const int biskuitHungerDelta = -15;

  static const String itemIdIkan = 'ikan';
  static const String itemNameIkan = 'Ikan Bakar';
  static const int priceIkan = 25;
  static const int ikanHungerDelta = -35;

  static const String itemIdObat = 'obat';
  static const String itemNameObat = 'Obat';
  static const int priceObat = 40;
  static const int obatHungerDelta = -30;
  static const int obatHappinessDelta = 30;

  static const String itemIdVitamin = 'vitamin';
  static const String itemNameVitamin = 'Vitamin';
  static const int priceVitamin = 35;
  static const int vitaminEnergyDelta = 40;

  static const String itemIdBola = 'bola';
  static const String itemNameBola = 'Bola';
  static const int priceBola = 30;

  // Shop, Inventory & Wallet Rules (Module B)
  static const int maxInventoryCapacity = 10;
  static const int minBuyQuantity = 1;
  static const int maxBuyQuantity = 5;
  static const int maxBolaOwned = 1;
  static const double sellRefundRatio = 0.5;
  static const int walletRecentTransactionsLimit = 20;

  // Twists (Appendix A)
  // TW-05: Expiring biscuits (48 hours after entering inventory)
  static const int biskuitExpiryHours = 48;

  // TW-09: Claimable allowance with consecutive day streak bonus
  static const int dailyAllowanceCoins = 20;
  static const int allowanceFirstClaimDay = 2; // Starts at Hour 24 (Day 2)
  static const int allowanceStreakBonusPerDay = 5;
  static const int allowanceMaxStreakBonus = 25;

  // Achievements (Module C, FR-PCP)
  static const String achievementIdSahabatPertama = 'sahabat_pertama';
  static const String achievementNameSahabatPertama = 'Sahabat Pertama';
  static const String achievementDescSahabatPertama =
      'Memberi makan peliharaan untuk pertama kali';
  static const int achievementRewardSahabatPertama = 10;

  static const String achievementIdDokterHewan = 'dokter_hewan';
  static const String achievementNameDokterHewan = 'Dokter Hewan';
  static const String achievementDescDokterHewan =
      'Memberi Obat ke peliharaan Sakit hingga tidak lagi Sakit';
  static const int achievementRewardDokterHewan = 15;

  static const String achievementIdPenjelajah = 'penjelajah';
  static const String achievementNamePenjelajah = 'Penjelajah';
  static const String achievementDescPenjelajah =
      'Mengklaim hadiah ekspedisi sebanyak 3 kali';
  static const int achievementRewardPenjelajah = 30;
  static const int penjelajahRequiredClaims = 3;

  static const String achievementIdKeluargaBesar = 'keluarga_besar';
  static const String achievementNameKeluargaBesar = 'Keluarga Besar';
  static const String achievementDescKeluargaBesar =
      'Memiliki 3 peliharaan sekaligus';
  static const int achievementRewardKeluargaBesar = 50;
  static const int keluargaBesarRequiredPets = 3;

  static const String achievementIdTumbuhDewasa = 'tumbuh_dewasa';
  static const String achievementNameTumbuhDewasa = 'Tumbuh Dewasa';
  static const String achievementDescTumbuhDewasa =
      'Seekor peliharaan mencapai tahap Dewasa untuk pertama kali';
  static const int achievementRewardTumbuhDewasa = 40;

  static const String achievementIdJuragan = 'juragan';
  static const String achievementNameJuragan = 'Juragan';
  static const String achievementDescJuragan =
      'Memiliki saldo koin minimal 300';
  static const int achievementRewardJuragan = 20;
  static const int juraganMinBalance = 300;

  // Exact Indonesian Error & Status Messages
  static const String msgOnExpedition = 'Sedang berekspedisi';
  static const String msgSick = 'Sedang sakit';
  static const String msgTooTired = 'Terlalu lelah';
  static const String msgNotSleepy = 'Belum mengantuk';
  static const String msgOutOfStock = 'Barang habis';
  static const String msgSickNeedMedicine = 'Sedang sakit, beri Obat dulu';
  static const String msgNotSick = 'Tidak sedang sakit';
  static const String msgStillFull = 'Masih kenyang';
  static const String msgVitaminAlreadyTaken = 'Sudah minum vitamin hari ini';
  static const String msgMaxPets = 'Maksimal 3 peliharaan';
  static const String msgNeedTeenPet = 'Butuh peliharaan Remaja';
  static const String msgInsufficientCoins = 'Koin tidak cukup';
  static const String msgMaxBola = 'Bola maksimal 1';
  static const String msgInventoryFull = 'Tas penuh';
  static const String msgShopUnavailable = 'Toko tidak bisa dibuka, coba lagi';
  static const String msgShopBusy = 'Toko sedang sibuk, coba lagi';
  static const String msgExpeditionUnavailable =
      'Ekspedisi tidak tersedia, coba lagi';
  static const String msgRewardFailed = 'Gagal mengambil hadiah, coba lagi';
  static const String msgNeedTeenStage = 'Butuh tahap Remaja';
  static const String msgNeedAdultStage = 'Butuh tahap Dewasa';
  static const String msgPetMustBeHealthy = 'Peliharaan harus sehat dulu';
  static const String msgLowEnergy = 'Energi kurang';
  static const String msgInvalidPetName =
      'Nama peliharaan harus 1-12 karakter dan unik';
  static const String msgAllowanceAlreadyClaimed =
      'Uang saku hari ini sudah diklaim';
  static const String msgAllowanceNotAvailableYet =
      'Uang saku baru tersedia mulai Hari 2 (Jam 24)';

  static String msgPetRanAway(String name) =>
      '$name kabur karena tidak dirawat';

  // Exact Transaction Descriptions
  static String txAllowance() => 'Uang saku';
  static String txPlay() => 'Main';
  static String txAdopt(String name) => 'Adopsi $name';
  static String txBuy(String itemName, int quantity) =>
      'Beli $itemName ×$quantity';
  static String txSell(String itemName) => 'Jual $itemName';
  static String txExpeditionReward(String destinationName) =>
      'Hadiah ekspedisi $destinationName';
  static String txExpeditionFullBag() => 'Hadiah (tas penuh)';
  static String txAchievement(String achievementName) =>
      'Pencapaian: $achievementName';
}
