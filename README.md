# PiaraKu

Aplikasi peliharaan virtual berbasis Flutter dengan arsitektur MVVM + Data Layer (Visual Programming Modul 3).

## Anggota Kelompok & Pembagian Modul

| Modul | Pemilik | Ruang Lingkup |
| --- | --- | --- |
| Shared (Day 1) | Semua Anggota | `game_rules.dart`, `domain/models/`, `domain/repositories/`, `storage_service.dart`, `ui/shared/`, `dependencies.dart`, `main.dart` |
| Modul A (Pets & Time) | Anggota A | `use_cases/pets/`, `pet_repository_impl.dart`, `game_clock_repository_impl.dart`, `ui/pets/`, `test/pets/` |
| Modul B (Shop & Wallet) | Anggota B | `use_cases/shop/`, `shop_service.dart`, `shop/inventory/wallet_repository_impl.dart`, `ui/shop/`, `test/shop/` |
| Modul C (Expeditions & Achievements) | Anggota C | `use_cases/expeditions/`, `expedition_service.dart`, `expedition/achievement_repository_impl.dart`, `ui/expeditions/`, `test/expeditions/` |

## Kode Twist

- **TW-05 (Expiring biscuits)**: Biskuit hilang dari inventaris 48 jam setelah masuk (2 biskuit awal masuk pada Jam 0).
- **TW-09 (Claimable allowance)**: Uang saku diklaim manual oleh pemain per hari (mulai Hari 2 / Jam 24), dengan bonus beruntun +5/hari hingga maksimal +25.

## Cara Menjalankan Aplikasi

```bash
flutter pub get
flutter run
```

## Cara Menjalankan Pengujian

```bash
flutter analyze
flutter test
```
