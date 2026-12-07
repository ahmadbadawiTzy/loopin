# LOOPIN — SYSTEM CLEANUP & SIMPLIFICATION REPORT

Tanggal: 7 Desember 2026  
Scope: Konsolidasi alur transaksi manual marketplace C2C, penghapusan kode legacy COD/payment gateway/wallet/payout, perapian Buyer/Seller/Admin/SQL/Edge Functions, serta verifikasi build & test suite.

---

## 1. Fitur yang Dipertahankan

- **Sistem Akun Multi-Role (Buyer & Seller dalam satu akun, Admin terpisah):**
  - Pengguna tetap dapat beralih peran Buyer/Seller pada aplikasi marketplace tanpa kehilangan produk, keranjang, wishlist, maupun riwayat transaksi.
  - Admin terisolasi di rute admin dengan `AdminShell` (`isCustomerMarketplaceRoute` diperketat di `lib/core/router/app_router.dart`).
- **Katalog, Pencarian, Filter, Wishlist, & Chat Produk:**
  - Explore produk, kategori, filter, detail produk, wishlist, keranjang (`CartRepository`), pelaporan, blokir penjual (`BlockedUsersStore`), dan komunikasi internal chat dalam aplikasi tetap dipertahankan.
- **Alur Transaksi Manual Payment (7 Status Inti):**
  - `waiting_payment` → `waiting_confirmation` → `processing` → `shipped` → `completed` (serta status terminal/eskalasi `cancelled` dan `disputed`).
- **Fitur Inti Penjual:**
  - Kelola profil toko (`SellerSetupPage`), metode pembayaran toko (`SellerPaymentMethodsPage` untuk QRIS & rekening bank), manajemen produk (`MyProductsPage`, `AddProductPage`, `EditProductPage`), verifikasi bukti bayar (`SellerPaymentVerificationsPage`), serta pengiriman & bukti resi (`SellerShipmentPage`).
- **Fitur Inti Admin:**
  - Dashboard ringkasan (`AdminDashboardPage` dengan `totalOrders` & `openDisputes` + `adminPendingProductsProvider`), manajemen user/seller, moderasi produk, kategori, monitoring transaksi (`AdminOrdersPage`), penyelesaian sengketa (`AdminDisputesPage`), serta audit log (`AdminLogsPage`).
- **Privasi Storage & Keamanan Akun:**
  - Bucket privat (`payment-proofs`, `seller-qris`, `evidence`), signed URL untuk bukti pembayaran, penghapusan akun yang aman (`supabase/functions/delete-account/index.ts`), dan pembatasan akses berbasis kepemilikan & `is_active_admin()`.

---

## 2. Fitur yang Disederhanakan

- **Konsolidasi Status Transaksi ke 7 Status Inti:**
  - `lib/core/constants/app_constants.dart` dan `lib/features/order/models/order.dart` serta `lib/core/widgets/app_badge.dart` (`AppBadgeType.order`) diseragamkan ke: `waiting_payment`, `waiting_confirmation`, `processing`, `shipped`, `completed`, `cancelled`, `disputed` (dengan fallback alias aman untuk data historis di database).
- **Satu Alur Checkout & Manual Payment:**
  - `lib/features/order/presentation/payment_page.dart` difokuskan untuk pemilihan metode pembayaran penjual (QRIS / transfer bank), switcher sub-order multi-penjual, unggah bukti pembayaran (`buyer_submit_payment_proof`), dan unggah ulang bila bukti ditolak.
  - `lib/features/order/presentation/order_detail_page.dart` diringkas agar hanya menampilkan aksi yang relevan pada 7 status inti (bayar, batalkan pending order, verifikasi penjual, input resi pengiriman, konfirmasi terima oleh pembeli, buka sengketa, serta peninjau bukti pembayaran `_OrderC2cDetailsSection`).
- **Penyederhanaan Profil & Operasional Penjual:**
  - `lib/features/seller/presentation/seller_pages.dart` dan `lib/features/profile/presentation/profile_page.dart` tidak lagi memaksa input rekening payout platform dan diarahkan ke `AppRoutes.sellerPaymentMethods`, `SellerPaymentVerificationsPage`, serta pesanan masuk.
- **Penyederhanaan Panel Transaksi Admin:**
  - `lib/features/admin/presentation/admin_transactions_pages.dart` memfokuskan filter `AdminOrdersPage` ke 7 status inti dengan `AppBadge`, serta menambahkan tautan detail order `/orders/${d['order_id']}` pada `AdminDisputesPage`.
- **Penyederhanaan Otomasi Auto-Complete SQL:**
  - Fungsi `public.auto_complete_delivered_orders()` pada `supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql` disederhanakan untuk menyelesaikan order `shipped` (> 7 hari tanpa sengketa) atau data historis `delivered` tanpa mutasi wallet/escrow.

---

## 3. Fitur dan Kode yang Dihapus

- **Edge Functions Payment Gateway:**
  - Dihapus seluruh direktori `supabase/functions/create-payment/` dan `supabase/functions/payment-webhook/`.
- **Widget & Controller Order Legacy:**
  - Dihapus `lib/features/order/presentation/widgets/order_confirmation_sheet.dart` (`OrderConfirmationSheet`).
  - Dihapus `OrderController` (`createOrder`, `updateOrderStatus`) di `lib/features/order/providers/order_provider.dart`.
  - Dihapus method legacy `createOrder`, `updateOrderStatus`, `sellerProcessOrder`, `markOrderDelivered` di `lib/features/order/data/order_repository.dart` dan handler `_handleUpdateStatus` / tombol COD / self-delivery di `lib/features/order/presentation/order_detail_page.dart`.
- **Sistem Wallet, Escrow, & Payout Penjual:**
  - Dihapus model/method/provider `SellerWallet`, `WalletTransaction`, dan `PayoutRequest` di `lib/features/seller/data/seller_repository.dart`.
  - Dihapus `SellerWalletPage` (`AppRoutes.sellerWallet`) dari `lib/features/seller/presentation/seller_pages.dart`, `lib/core/router/route_names.dart`, `lib/core/router/app_router.dart`, serta menu `Pendapatan & Dompet` di `lib/features/profile/presentation/profile_page.dart`.
  - Dihapus `AdminPayoutsPage`, `adminPayoutsListProvider` (`AppRoutes.adminPayouts`), serta item navigasi `Payout` dari `lib/features/admin/presentation/widgets/admin_shell.dart` dan `lib/features/admin/presentation/admin_transactions_pages.dart`.
- **Dead Route Register:**
  - Dihapus `AppRoutes.register` dari `lib/core/router/route_names.dart` dan `lib/core/router/app_router.dart`.
- **RPC Database Legacy yang Dinonaktifkan/Dihapus:**
  - Ditambahkan `REVOKE ALL` dan `DROP FUNCTION IF EXISTS` di `supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql` untuk:
    - `public.process_payment_webhook(text, text, jsonb)`
    - `public.seller_process_order(uuid)`
    - `public.mark_order_delivered(uuid, text, text)`
    - `public.request_seller_payout(integer)`
    - `public.admin_process_payout(uuid, text, text)`

---

## 4. Perubahan Database

- **Migration `supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql` (disiapkan lokal, belum di-apply ke remote):**
  - Mendukung alur manual payment: metode pembayaran penjual (`SellerPaymentMethod`), pengajuan & verifikasi bukti bayar (`buyer_select_payment_method`, `buyer_submit_payment_proof`, `seller_verify_payment`), pembatalan pending order (`buyer_cancel_pending_order`), dan kedaluwarsa otomatis (`expire_overdue_manual_payments`).
  - Memastikan `buyer_confirm_delivery`, `seller_submit_shipment`, dan `admin_resolve_dispute` berjalan per sub-order tanpa penulisan ke `seller_wallets` atau `wallet_transactions`, serta mengembalikan stok/status produk dengan aman saat refund/sengketa.
  - Membersihkan `auto_complete_delivered_orders()` agar bebas dari `seller_wallets` dan `wallet_transactions`, serta menonaktifkan 5 RPC legacy (gateway, self-delivery, seller_process_order, wallet payout).
  - Menjaga integritas FK (termasuk `payout_requests_processed_by_fkey` `on delete set null` agar kompatibel dengan tabel historis tanpa merusak data lama).
- **Edge Function `supabase/functions/delete-account/index.ts`:**
  - Disesuaikan agar pengecekan order aktif mengecualikan status `rejected`, `refunded`, dan `payment_expired`.

---

## 5. Perbaikan Bug

- **`authState.isLoading` Router Guard (`lib/core/router/app_router.dart`):** Mencegah redirect prematur saat status sesi autentikasi masih dimuat, serta memperketat `isCustomerMarketplaceRoute`.
- **`AdminRepository.saveCategory` (`lib/features/admin/data/admin_repository.dart`):** Melengkapi pengisian `slug` dan `updated_at` saat simpan kategori.
- **`AdminDashboardPage` Pending Panel (`lib/features/admin/presentation/admin_dashboard_page.dart`, `admin_provider.dart`):** Memisahkan `adminPendingProductsProvider` agar panel moderasi di dashboard terisolasi dari filter halaman produk lain.
- **`AdminLogsPage` Filter (`lib/features/admin/presentation/admin_logs_page.dart`):** Menambahkan chip filter `'Transaksi'` (`order`).
- **`AdminDisputesPage` Dialog State (`lib/features/admin/presentation/admin_transactions_pages.dart`):** Memperbaiki validasi & pembersihan (`dispose`) controller dialog resolusi sengketa.
- **`CartRepository.getCartItems` (`lib/features/cart/`):** Melewati item keranjang yang relasi `products`-nya `null` agar tidak melempar error parsing.
- **Anti False-Success pada `ForgotPasswordPage` & `ReportController`:** Menangani kegagalan backend secara jujur alih-alih menampilkan pesan sukses semu.
- **`AuthRepository` Account Status Check:** Menggunakan `account_status` sebagai pengganti `is_banned`.
- **`MyProductsPage` Error Handling:** Menambahkan penanganan `try-catch` saat memuat/mengelola produk penjual.
- **`SellerShipmentPage` Initial Courier (`lib/features/order/presentation/seller_shipment_page.dart`):** Menginisialisasi `_courier` dari `order.courier`.
- **`ExplorePage` Active Category Chip (`lib/features/catalog/presentation/explore_page.dart`):** Menampilkan nama kategori yang tepat pada chip filter aktif.
- **`ProductDetailPage` Access Guards (`lib/features/catalog/presentation/product_detail_page.dart`):** Memblokir akun Admin untuk aksi add-to-cart/chat dan menyembunyikan menu laporkan produk untuk pemilik produk sendiri.
- **`LegalPage` Copywriting (`lib/features/legal/presentation/legal_page.dart`):** Menyesuaikan teks legal dengan alur pembayaran langsung antar pengguna tanpa escrow/payment gateway.

---

## 6. Hasil Pengujian

Seluruh verifikasi dijalankan ulang setelah perubahan kode & SQL migration terakhir:

1. **Audit Sisa Kode Legacy (`grep -rnE` pada `lib/`, `test/`, `supabase/functions/`):**
   - Tidak ditemukan sisa referensi ke `sellerWallet`, `adminPayout`, `wallet_transactions`, `seller_wallets`, `payout_requests`, `markOrderDelivered`, `sellerProcessOrder`, `OrderController`, `create-payment`, `payment-webhook`, maupun `OrderConfirmationSheet` (exit code `1` / 0 match).
2. **Audit Dependensi `pubspec.yaml`:**
   - Seluruh 11 paket pada `pubspec.yaml` (`supabase_flutter`, `shared_preferences`, `flutter_riverpod`, `go_router`, `url_launcher`, `image_picker`, `flutter_image_compress`, `cached_network_image`, `intl`, `uuid`, `google_sign_in`) masih diimpor aktif di `lib/`.
3. **Formatting (`dart format --output=none --set-exit-if-changed lib test`):**
   - Lolos (`Formatted 122 files (0 changed) in 1.00 seconds.`, exit code `0`).
4. **Static Analysis (`dart analyze lib test`):**
   - `0` error dan `0` warning (exit code `0`).
   - Tercatat `90 issues found.` seluruhnya berlevel `info` (mayoritas `deprecated_member_use` untuk `'package:flutter/material.dart'` pada Flutter SDK >3.47.0 prerelease, serta beberapa info `avoid_dynamic_calls`, `unawaited_futures`, `unnecessary_underscores`).
5. **Automated Test Suite (`flutter test --reporter compact`):**
   - `82/82` unit & widget test lulus (`All tests passed!`, exit code `0`).
6. **Build APK Check (`flutter build apk --debug --android-skip-build-dependency-validation`):**
   - Berhasil (`✓ Built build/app/outputs/flutter-apk/app-debug.apk` dalam `51,7s`, exit code `0`).
   - Catatan Gradle warning: plugin `flutter_image_compress_common` masih menggunakan Kotlin Gradle Plugin (KGP).

---

## 7. Masalah yang Masih Tersisa

1. **Sinkronisasi Migration & Edge Function ke Supabase Remote (`jgstolvsgjriamhffazx`):**
   - Berdasarkan pengecekan MCP read-only (`list_migrations`), remote Supabase saat ini baru mencatat migration `20261201081407` (`wishlist_items`). File `20261201010000_harden_rls_and_storage.sql`, `20261201020000_account_deletion_infrastructure.sql`, `20261207010000_c2c_marketplace_flow.sql`, dan `20261207020000_manual_payment_and_phase0_fixes.sql` masih berada di workspace lokal dan perlu ditinjau lalu diterapkan dengan `supabase db push` / deployment terkelola.
   - Edge Function `delete-account` di remote masih versi `2`; pembaruan terbaru pada `supabase/functions/delete-account/index.ts` perlu di-deploy ulang ke remote agar status `rejected`, `refunded`, dan `payment_expired` tidak menghalangi hapus akun di production.
2. **Jadwal Cron Job Otomatis Backend:**
   - Fungsi `expire_overdue_manual_payments()` dan `auto_complete_delivered_orders()` hanya dapat dieksekusi oleh `service_role`; perlu dijadwalkan via `pg_cron` atau Edge Scheduler setelah migration diterapkan ke remote.
3. **Info Lint SDK & Peringatan Gradle:**
   - 90 `info` dari `dart analyze` (termasuk `deprecated_member_use` pada Flutter >3.47 serta beberapa `avoid_dynamic_calls` / `unawaited_futures`) dan peringatan KGP pada `flutter_image_compress_common` belum dibersihkan karena tidak memblokir build/test saat ini.
4. **Pengujian E2E End-to-End pada Device Real Terhadap Backend Baru:**
   - Uji E2E transaksi penuh (Checkout → Pilih Metode Bayar → Upload Bukti → Verifikasi Penjual → Kirim + 3 Foto Bukti → Selesai / Sengketa) pada perangkat fisik belum dijalankan terhadap backend yang sudah dimigrasi karena migration `20261207020000` belum diterapkan ke database remote.
