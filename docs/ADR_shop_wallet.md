# Architecture Decision Record — Modul B (Shop & Wallet)

Dokumen ini mencatat keputusan arsitektur untuk Modul B (Toko & Dompet) sesuai tugas anggota (Justin).

---

## ADR-B-1: Desain ShopService & Katalog Item (Modul B)

**Author:** Justin (Modul B — Toko & Dompet)

**Context:**
`FR-TKO-01/02/03` mensyaratkan toko dengan katalog item yang dapat dibeli, dan `FR-PET-06` mensyaratkan efek item saat digunakan (mengurangi lapar, menambah senang, menambah energi). Katalog item harus tersedia sebagai sumber data tunggal untuk pembelian dan pemakaian.

**Decision:**
`ShopService` menyediakan daftar `ShopItem` statis dengan 5 item: Biskuit, Ikan Bakar, Obat, Vitamin, Bola. Setiap item memiliki atribut `id`, `name`, `price`, `type`, `hungerRestore`, `happinessRestore`, `energyRestore`. Item dapat diakses melalui `ShopItem.knownById(itemId)` untuk lookup cepat.

**Rationale:**
Katalog statis memastikan semua item memiliki harga dan efek yang konsisten di seluruh aplikasi (`NFR-ARS-10` single source of truth). `ShopItem.knownById()` memudahkan akses dari use case dan UI tanpa perlu query ke service berulang kali.

**Rejected alternative:**
Menyimpan katalog item di database atau SharedPreferences. Ditolak karena menambah kompleksitas tanpa manfaat untuk data yang statis dan tidak berubah.

**Consequences:**
Menambah item baru memerlukan modifikasi pada `ShopService` dan `ShopItem.knownById()`, tetapi memastikan konsistensi harga dan efek di seluruh aplikasi.

---

## ADR-B-2: Logika Pembelian & Penjualan Item (Modul B)

**Author:** Justin (Modul B — Toko & Dompet)

**Context:**
`FR-TKO-04/05/06/07` mensyaratkan pembelian mengurangi koin, penjualan memberikan 50% harga beli, saldo dihitung dari riwayat transaksi, dan saldo tidak boleh negatif. `NFR-DAT-01` mensyaratkan data tersimpan secara persisten.

**Decision:**
- `BuyItemUseCase` memvalidasi: kapasitas tas (max 10), Bola maksimal 1, koin mencukupi, item tersedia. Setelah validasi, memanggil `WalletRepository.addTransaction(amount: -harga)` dan `InventoryRepository.addItem()`.
- `SellItemUseCase` memvalidasi item ada di tas, kemudian memanggil `WalletRepository.addTransaction(amount: sellPrice)` dan `InventoryRepository.consumeItem()`.
- `WalletRepository` menghitung balance secara dinamis dari `initialCoins + sum(transactions)`, tanpa menyimpan field saldo terpisah.

**Rationale:**
Validasi di use case memastikan aturan bisnis terpusat (`NFR-ARS-05`). Balance dihitung dari transaksi untuk menghindari inkonsistensi antara saldo dan riwayat (`FR-TKO-06`, `NFR-DAT-01`).

**Rejected alternative:**
Menyimpan saldo sebagai integer terpisah di SharedPreferences. Ditolak karena berisiko inkonsistensi saat persistensi gagal parsial.

**Consequences:**
Setiap transaksi wajib melalui `WalletRepository.addTransaction()`. Refund penjualan adalah 50% (dibulatkan ke bawah) dari harga beli.

---

## ADR-B-3: Double-Click Guard & Validasi UI (Modul B)

**Author:** Justin (Modul B — Toko & Dompet)

**Context:**
`ShopScreen` dan `WalletScreen` menerima input dari pengguna untuk membeli dan menjual item. Tanpa perlindungan, double-click dapat menyebabkan transaksi duplikat.

**Decision:**
`ShopViewModel` menggunakan `doubleClickGuard` (flag boolean dengan debounce) untuk mencegah pemanggilan `buyItemUseCase` atau `sellItemUseCase` berulang kali dalam waktu singkat. Setiap aksi membatalkan flag sebelumnya sebelum memulai yang baru.

**Rationale:**
Mencegah transaksi duplikat yang dapat mengurangi koin secara berlebihan atau menambah item duplikat di inventaris.

**Rejected alternative:**
Mengandalkan validasi di repository saja. Ditolak karena repository tidak memiliki konteks waktu antar-klik dari UI.

**Consequences:**
Pengguna harus tunggu sejenak sebelum melakukan aksi pembelian/penjualan berikutnya, tetapi transaksi aman dari duplikasi.
