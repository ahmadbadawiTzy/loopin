# Laporan Penyederhanaan Customer Experience Loopin

Dokumen ini merangkum hasil audit dan implementasi **Customer Experience Cleanup** pada aplikasi Loopin, agar alur belanja Customer lebih ringan, intuitif, konsisten dengan sistem **Manual Payment with Payment Proof**, serta tetap menjaga seluruh fitur aktif tanpa memodifikasi alur Seller/Admin maupun skema database.

---

## 1. Temuan Audit Awal

1. **Navigasi Utama Tidak Fokus ke Customer**
   - `MainShell` dan `StatefulShellRoute.indexedStack` di `lib/core/router/app_router.dart` sebelumnya memuat 5 tab: `Beranda`, `Jelajah`, `Jual`, `Produk Saya`, dan `Profil`.
   - Menu Seller (`Jual` dan `Produk Saya`) bercampur langsung di navigasi utama Customer, sementara halaman penting Customer (`Favorit` dan `Pesanan`) harus diakses lewat rute terpisah.
2. **Halaman Beranda (`HomePage`) Kurang Ringkas**
   - Terdapat banner dekoratif `CatalogHero` yang memakan ruang vertikal di atas layar sebelum produk tampil.
   - Terdapat ikon `WishlistLink` duplikat di AppBar.
3. **Detail Produk (`ProductDetailPage`) Memuat Copywriting Usang**
   - `DisclaimerBanner` menampilkan catatan transaksi mandiri via WhatsApp yang sudah tidak relevan dengan alur transaksi manual di dalam aplikasi Loopin.
4. **Checkout (`CheckoutPage`) Belum Selaras dengan Manual Payment & RPC Server**
   - Opsi pembayaran masih menampilkan metode payment gateway lama (`Virtual Account (VA)` dan `E-Wallet`).
   - Perhitungan biaya layanan client (`2% min Rp 2.000`) tidak cocok dengan RPC `checkout_cart_or_items` (`v_service_fee := 2500` dan `v_shipping_cost := 15000` per item produk).
   - Terdapat baris `Diskon: Rp 0` yang tidak fungsional dan belum ada penyimpanan/prefill data alamat pengiriman terakhir.
5. **Halaman Pesanan (`MyOrdersPage`) Mencampur Role & Status**
   - Tab sebelumnya hanya memisahkan `Pesanan Saya` dan `Pesanan Masuk (Penjual)` dalam satu layar Customer, sehingga Customer sulit memfilter pesanan aktif vs selesai vs dibatalkan.

---

## 2. Perubahan yang Diimplementasikan

### A. Navigasi Utama Customer (4 Tab)
- **`lib/core/widgets/main_shell.dart`** & **`lib/core/router/app_router.dart`**:
  - Menyederhanakan `NavigationBar` dan `StatefulShellRoute.indexedStack` menjadi 4 tab utama Customer:
    1. **Beranda** (`/`)
    2. **Favorit** (`/wishlist`)
    3. **Pesanan** (`/orders`)
    4. **Profil** (`/profile`)
  - Memindahkan rute `AppRoutes.explore`, `AppRoutes.sell`, dan `AppRoutes.myProducts` menjadi `GoRoute` reguler (`context.push(...)`) sehingga tetap dapat diakses penuh tanpa memenuhi bottom navigation bar.
  - Rute `/seller/orders` diarahkan ke `MyOrdersPage(isSellerView: true)` khusus untuk tampilan pesanan masuk Seller.

### B. Halaman Beranda (`HomePage`)
- **`lib/features/catalog/presentation/home_page.dart`**:
  - Menghapus banner dekoratif `CatalogHero` sehingga fokus langsung tertuju pada pencarian, filter kategori, dan grid produk.
  - Menghapus `WishlistLink` duplikat dari AppBar karena menu **Favorit** sudah tersedia langsung di bottom navigation.
  - Search bar terhubung langsung ke `AppRoutes.explore` melalui `context.push(AppRoutes.explore)` lengkap dengan tombol filter.

### C. Detail Produk (`ProductDetailPage`)
- **`lib/features/catalog/presentation/product_detail_page.dart`**:
  - Menghapus `DisclaimerBanner()` yang berisi teks transaksi WhatsApp usang agar tampilan detail produk lebih bersih dan relevan dengan transaksi di dalam aplikasi.

### D. Checkout (`CheckoutPage`)
- **`lib/features/order/presentation/checkout_page.dart`**:
  - Mengganti opsi pembayaran lama dengan metode **Manual Payment** (`QRIS Penjual` dan `Transfer Bank Penjual`, default `'qris'`).
  - Menyelaraskan kalkulasi `serviceFee` (`widget.products.length * 2500`) dan `shippingCost` (`widget.products.length * 15000`) agar identik dengan perhitungan server di RPC `checkout_cart_or_items`.
  - Menghapus baris `Diskon: Rp 0`.
  - Menambahkan penyimpanan dan prefill otomatis via `SharedPreferences` untuk `checkout_recipient_name`, `checkout_recipient_phone`, dan `checkout_shipping_address`.

### E. Halaman Pesanan (`MyOrdersPage`)
- **`lib/features/order/presentation/my_orders_page.dart`**:
  - Mengelompokkan pesanan Customer menjadi 3 tab yang jelas: **Berlangsung**, **Selesai**, dan **Dibatalkan**.
  - Mempertahankan dukungan mode penjual melalui parameter `isSellerView: true` untuk rute `/seller/orders` serta tombol kembali kondisional saat `Navigator.of(context).canPop()`.

### F. Profil (`ProfilePage`)
- **`lib/features/profile/presentation/profile_page.dart`**:
  - Menambahkan shortcut **Jual Pakaian** (`/sell`) dan **Produk Saya** (`/my-products`) ke dalam section **Mode Penjual**, sehingga pengguna tetap mudah berpindah dan mengelola toko tanpa memadati navigasi utama Customer.

---

## 3. File & Widget yang Dihapus

1. `lib/features/catalog/presentation/widgets/catalog_hero.dart` — banner dekoratif `CatalogHero` dihapus.
2. `test/widget/catalog_hero_test.dart` — widget test untuk `CatalogHero` dihapus seiring penghapusan widget.
3. Class `DisclaimerBanner` di `lib/core/widgets/state_views.dart` — dihapus karena sudah tidak dipakai di halaman mana pun.

---

## 4. Cakupan Pengujian & Verifikasi

Pengujian widget baru ditambahkan di `test/widget/customer_cleanup_test.dart` menggunakan pendekatan TDD (Red-Green) yang memverifikasi:
1. `MainShell` hanya menampilkan 4 destinasi Customer (`Beranda`, `Favorit`, `Pesanan`, `Profil`).
2. `HomePage` tidak lagi menampilkan banner `CatalogHero` dan langsung menampilkan daftar produk.
3. `MyOrdersPage` membagi pesanan Customer ke dalam tab `Berlangsung`, `Selesai`, dan `Dibatalkan`.
4. `CheckoutPage` hanya menampilkan opsi pembayaran manual (tanpa `Virtual Account`) dan total harga cocok dengan perhitungan server (`Rp 117.500` untuk produk Rp 100.000 + ongkir Rp 15.000 + biaya layanan Rp 2.500).

### Hasil Eksekusi Perintah Verifikasi
- `dart format lib test && dart analyze lib test && flutter test --reporter compact`:
  - Exit code `0` — format bersih, 0 analyzer error/warning, **87 tests passed** (`All tests passed!`).
- `flutter build apk --debug --android-skip-build-dependency-validation`:
  - Exit code `0` — Gradle `assembleDebug` selesai dalam `17,2s` dan menghasilkan `build/app/outputs/flutter-apk/app-debug.apk`.
