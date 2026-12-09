# Architecture Decision Records (ADRs) — PiaraKu

Dokumen ini mencatat keputusan arsitektur tim PiaraKu sesuai Appendix B SRS v1.0.
Setiap anggota menulis minimal 2 ADR.

---

## ADR-1: Inter-Module Contract via Pure-Dart Abstract Repositories & AchievementEvaluator
Author: Kelompok (Day 1 Consensus — Richardo, Justin, Ilham)

**Context:**
Modul A (Pets & Time), Modul B (Shop & Wallet), dan Modul C (Expeditions & Achievements) saling bergantung (`FR-PET-03/05/07`, `FR-WKT-02/04`, `FR-EKS-04/05`, `FR-PCP-02`) namun harus dikembangkan secara paralel oleh 3 anggota tanpa menyentuh implementasi satu sama lain (`NFR-ARS-05`, `NFR-ARS-06`, `NFR-ARS-07`).

**Decision:**
Seluruh kontrak antar-modul didefinisikan pada Day 1 di `lib/domain/repositories/` sebagai abstract class pure Dart (tanpa import Flutter): `PetRepository`, `GameClockRepository`, `ShopRepository`, `InventoryRepository`, `WalletRepository`, `ExpeditionRepository`, dan `AchievementRepository` beserta `AchievementEvaluator` untuk memicu evaluasi achievement secara langsung (`FR-PCP-02`).

**Rationale:**
Mengikuti aturan Flutter Guide to App Architecture (Dependency Inversion & separation of concerns) dan `NFR-ARS-06` agar tiap modul hanya bergantung pada kontrak abstrak modul lain, serta memungkinkan unit test menggunakan fake repository (`NFR-TST-01`).

**Rejected alternative:**
Membuat repositori saling memanggil secara langsung atau memakai concrete implementation antar-modul. Ditolak karena melanggar `NFR-ARS-05` dan `NFR-ARS-06` serta memicu merge conflict saat pengembangan paralel.

**Consequences:**
Memerlukan sedikit boilerplate interface dan sinkronisasi signature di Day 1, tetapi membuat tiap modul dapat dikompilasi, diuji dengan fake, dan di-merge secara independen.

---

## ADR-2: Implementasi Group Twist TW-05 (Expiring Biscuits) & TW-09 (Claimable Allowance)
Author: Richardo (Day 1 & Modul A)

**Context:**
Kelompok mendapatkan dua twist dari Appendix A:
1. `TW-05`: Biskuit menghilang dari inventaris 48 jam setelah masuk (biskuit awal dianggap masuk pada Jam 0).
2. `TW-09`: Uang saku tidak ditambahkan otomatis; pemain menekan tombol Claim pada hari tersebut (`Day n = Hour 24(n-1)..24n-1`). Klaim berturut-turut menambah bonus +5 per hari, maksimal +25.

**Decision:**
- Untuk `TW-05`: `InventoryItem` menyimpan daftar `acquiredHours` (FIFO per unit) dan `InventoryRepository` menyediakan `removeExpiredItems(int currentHour)`. `AdvanceTimeUseCase` (Modul A) memanggil `removeExpiredItems(newHour)` pada setiap pergantian jam di `FR-WKT-02`.
- Untuk `TW-09`: `GameClockRepository` menyimpan `lastAllowanceClaimedDay` dan `allowanceStreak` dalam `GameClockState` (`NFR-DAT-01`), sedangkan `ClaimAllowanceUseCase` dan tombol klaim ditempatkan di Modul A (`PetViewModel` & `PetScreen`) serta menggantikan penambahan otomatis pada `FR-WKT-04`.

**Rationale:**
Sesuai aturan single source of truth & data ownership (`NFR-ARS-07`), `InventoryRepository` tetap menjadi satu-satunya pemilik data inventaris dan `GameClockRepository` menjadi pemilik status hari/jam; logika lintas-modul (`AdvanceTimeUseCase`, `ClaimAllowanceUseCase`) tetap berada di lapisan use-case (`NFR-ARS-05`).

**Rejected alternative:**
Menyimpan timer kedaluwarsa biskuit di `PetRepository` atau memindahkan seluruh logika uang saku ke UI/ViewModel. Ditolak karena melanggar kepemilikan data `NFR-ARS-07` dan memisahkan logika bisnis ke ViewModel (`NFR-ARS-01`).

**Consequences:**
`TC-08` menyesuaikan alur `TW-09` (uang saku masuk setelah tombol Klaim ditekan pada Hari 2+, bukan otomatis saat melewati Jam 24), dan seluruh unit Biskuit perlu mencatat `acquiredHours` saat ditambah/dikonsumsi.

---

## ADR-3: Saldo Koin Dihitung dari Riwayat Transaksi (FR-TKO-06)
Author: Kelompok (Day 1 Consensus — Richardo, Justin, Ilham)

**Context:**
`FR-TKO-06` mensyaratkan saldo koin selalu sama dengan `100 + jumlah seluruh transaksi`, dan `FR-TKO-07` melarang saldo negatif. Kelompok harus memilih apakah saldo disimpan sebagai field terpisah atau dihitung dari riwayat transaksi.

**Decision:**
`WalletRepository` menghitung `balance` secara dinamis dari `GameRules.initialCoins + sum(transactions)` (`WalletTransaction`), tanpa menyimpan field saldo terpisah di `StorageService`.

**Rationale:**
Mengikuti prinsip single source of truth dari Flutter Architecture Case Study, sehingga saldo dan riwayat transaksi tidak pernah bisa tidak sinkron akibat kegagalan parsial atau bug pembaruan ganda.

**Rejected alternative:**
Menyimpan integer `balance` terpisah di `SharedPreferences` di samping daftar transaksi. Ditolak karena berisiko inkonsistensi data saat persistensi (`NFR-DAT-01`) dan menambah beban sinkronisasi.

**Consequences:**
Setiap perubahan saldo wajib melalui `WalletRepository.addTransaction` (`FR-TKO-05`), dan `getTransactions()` memuat seluruh riwayat untuk menghitung saldo (aman karena skala data lokal kecil).

---

## ADR-4: Status dan Stage Peliharaan sebagai Derived Getters (NFR-ARS-08)
Author: Richardo

**Context:**
`NFR-ARS-08` dan `Section 3.3` menetapkan bahwa status kesehatan (`Sakit`, `Lapar`, `Lelah`, `Sehat`) dan tahap pertumbuhan (`Bayi`, `Remaja`, `Dewasa`) tidak boleh disimpan sebagai field terpisah, melainkan diturunkan dari statistik (`hunger`, `happiness`, `energy`, `ageHours`, `carePoints`).

**Decision:**
`Pet` di `lib/domain/models/pet.dart` mendefinisikan `PetStatus get status` dan `PetStage get stage` sebagai getter terkomputasi, serta `PetRepositoryImpl` hanya menyerialisasi angka mentah (`toJson`/`fromJson`) tanpa menyimpan `status` ataupun `stage`.

**Rationale:**
Sesuai *Flutter Design Patterns and Best Practices* (immutability & derived state) dan `NFR-ARS-08`, data yang dapat dihitung tidak boleh diduplikasi agar tidak terjadi state yang tidak konsisten setelah `Feed`, `Play`, atau `AdvanceTime`.

**Rejected alternative:**
Menyimpan enum `status` dan `stage` sebagai field di `Pet` dan memperbaruinya secara manual di setiap use case. Ditolak karena rawan terlupa pada salah satu jalur mutasi dan melanggar `NFR-ARS-08`.

**Consequences:**
Tidak ada biaya sinkronisasi status/stage pada mutasi apa pun; evaluasi status/stage terjadi secara deterministik dengan kompleksitas O(1) setiap kali diakses.

---

## ADR-5: Orkestrasi Jam-demi-Jam dan Pemisahan HasStartedGame pada Modul A
Author: Richardo

**Context:**
`FR-WKT-02` mensyaratkan 6 langkah berurutan untuk setiap 1 jam kemajuan waktu (termasuk saat `Sleep` +3 jam pada `FR-PET-04`), sedangkan `FR-PET-09` (`TC-06`) mengharuskan layar tetap menampilkan tombol adopsi gratis ketika semua peliharaan kabur tanpa kembali ke layar onboarding pertama (`UI-01`).

**Decision:**
`AdvanceTimeUseCase` mengeksekusi loop per 1 jam secara sekuensial agar ambang jam ke-24 (kabur), jam ke-48 (TW-05 biskuit kedaluwarsa), dan `endHour` ekspedisi (`FR-EKS-04`) diproses tepat pada waktunya. Selain itu, `PetRepositoryImpl` memisahkan flag `hasStartedGame` dari `pets.isEmpty` agar `MainShellScreen` hanya menampilkan `FirstNameScreen` saat game pertama kali dimulai.

**Rationale:**
Mengikuti aturan *business logic in use cases* (`NFR-ARS-05`) dari Flutter Guide to App Architecture sehingga `SleepPetUseCase` cukup mendelegasikan durasi 3 jam ke `AdvanceTimeUseCase` tanpa duplikasi logika.

**Rejected alternative:**
Mengalikan delta stat dengan `hours` sekaligus (mis. `hunger + 30` langsung) untuk `Sleep`. Ditolak karena dapat melewatkan jam tepat saat peliharaan kabur (`consecutiveSickHours == 24`), kedaluwarsa biskuit (`TW-05`), atau selesainya ekspedisi (`FR-EKS-04`).

**Consequences:**
Loop per jam sedikit lebih panjang untuk durasi besar, tetapi menjamin seluruh aturan `FR-WKT-02`, `FR-PET-09`, `FR-EKS-04`, dan `TW-05` tetap akurat pada tiap jam.

---

## ADR-6: Ekspedisi Simulasi & Evaluasi Achievement Secara Terpusat (Modul C)
Author: Ilham (Modul C — Ekspedisi & Pencapaian)

**Context:**
`FR-EKS-01/02/03/04` mensyaratkan sistem ekspedisi dengan simulasi waktu, pemilihan tujuan, dan klaim hadiah. `FR-PCP-01/02` mensyaratkan pencapaian (achievement) yang terkunci/terbuka berdasarkan kondisi tertentu (misalnya: pertama kali memberi makan, pertama kali memberi obat, klaim ekspedisi 3 kali, memiliki 3 peliharaan, peliharaan dewasa pertama kali, saldo koin minimal 300). Modul C perlu mengimplementasikan keduanya tanpa bergantung langsung pada implementasi konkret Modul A atau B (`NFR-ARS-06`, `NFR-ARS-07`).

**Decision:**
- `ExpeditionService` menyediakan daftar `ExpeditionDestination` simulasi dengan atribut `durationHours`, `minEnergy`, `energyCost`, `minStage`, `coinMin`, `coinMax`.
- `ExpeditionRepositoryImpl` menyimpan daftar ekspedisi aktif dan pending reward, serta menyediakan `completeFinishedExpeditions(currentHour)` yang menandai ekspedisi selesai dan membuat entri `PendingReward`.
- `ClaimRewardUseCase` memproses klaim hadiah dari `PendingReward`, menambahkan koin melalui `WalletRepository.addTransaction`, dan memicu `AchievementEvaluator.onExpeditionRewardClaimed()`.
- `AchievementTracker` (mengimplementasikan `AchievementEvaluator`) mengevaluasi semua kondisi achievement saat dipicu oleh event dari Modul A dan B (pet fed, pet adopted, clock advanced, balance changed, expedition reward claimed).
- Semua achievement disimpan di `AchievementRepositoryImpl` dengan status `isUnlocked` dan `unlockedAtHour`.

**Rationale:**
Memisahkan logika ekspedisi dan achievement ke dalam Modul C agar Modul A dan B tidak perlu mengetahui detail implementasi (`NFR-ARS-05`). `AchievementTracker` sebagai evaluator tunggal memastikan kondisi achievement dievaluasi konsisten dari semua titik pemicu (`FR-PCP-02`).

**Rejected alternative:**
Membiarkan setiap modul mengevaluasi achievement sendiri-sendiri. Ditolak karena akan menyebabkan duplikasi logika dan risiko kondisi achievement tidak sinkron (`NFR-ARS-01`).

**Consequences:**
Modul C menjadi pemilik tunggal untuk logika ekspedisi dan achievement. Perubahan pada kondisi achievement perlu dilakukan di `AchievementTracker` (Modul C) tanpa menyentuh Modul A atau B.
