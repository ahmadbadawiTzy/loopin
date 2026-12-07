# LOOPIN — FULL APPLICATION AUDIT, BUG INVESTIGATION & TRANSACTION FLOW ANALYSIS

**Tanggal Audit:** 7 Desember 2026  
**Scope:** Aplikasi Flutter (`lib/`), Automated Tests (`test/`), Supabase Edge Functions (`supabase/functions/`), SQL Migrations (`supabase/migrations/`), serta Live Supabase Project (`jgstolvsgjriamhffazx`).  
**Status Fase:** Audit & Investigasi Read-Only (tanpa modifikasi kode aplikasi, skema database, maupun data production).

---

## 1. Executive Summary

Loopin adalah marketplace pakaian pre-loved C2C berbasis Flutter (Riverpod + GoRouter) dan Supabase (PostgreSQL, Auth, Storage, Realtime, Edge Functions). Secara fondasi, aplikasi ini sudah memiliki banyak komponen C2C modern: migrasi database transaksi atomik (`checkout_cart_or_items`, `process_payment_webhook`, `buyer_confirm_delivery`, `admin_resolve_dispute`, `request_seller_payout`), pemisahan `AdminShell` vs `MainShell`, serta perlindungan RLS pada seluruh 24 tabel publik.

Namun, hasil audit menyeluruh menemukan **kesenjangan kritis antara kode Flutter/SQL lokal, infrastruktur Supabase yang ter-deploy, dan integritas alur transaksi**:

1. **Infrastruktur Pembayaran Belum Aktif di Remote:** Edge Function `create-payment` dan `payment-webhook` yang ada di `supabase/functions/` **belum ter-deploy** ke project Supabase aktif (`list_edge_functions` hanya menampilkan `delete-account`). Akibatnya, alur pembayaran gateway belum dapat berjalan end-to-end di environment live.
2. **Cacat Finansial & Stok pada Refund / Webhook (P0):**
   - `admin_resolve_dispute` (`resolved_refund`) tidak mengembalikan `products.status` ke `'available'` dan `stock_quantity` ke `1`, serta menandai seluruh record `payments` dalam satu `checkout_group_id` sebagai `'refunded'` meskipun hanya satu sub-order yang di-refund pada checkout multi-seller.
   - `payment-webhook` untuk Xendit memetakan seluruh status selain `PAID`/`SETTLED`/`EXPIRED` (mis. `PENDING`) langsung menjadi `'failed'`, berisiko membatalkan pesanan yang masih menunggu pembayaran.
   - `create-payment` tidak memvalidasi `status == 'pending'` / `expires_at` dan tidak menggunakan kembali `payment_url` yang sudah ada.
   - `mark_order_delivered` mengizinkan seller menandai pesanan `'delivered'` secara sepihak tanpa bukti POD wajib.
3. **Pesanan & Dana Berpotensi Macet (P1):** Tidak ada cron/worker untuk auto-cancel pesanan `pending_payment` yang melewati `payment_expires_at`, dan tidak ada auto-complete setelah `inspection_deadline_at` (2 hari) berakhir.
4. **Ketidaksinkronan Migration & Schema (P1):** Dari 4 file migrasi di `supabase/migrations/`, baru 1 (`wishlist_items`) yang tercatat di riwayat migrasi Supabase; 7 foreign key baru pada `20261207010000_c2c_marketplace_flow.sql` merujuk `profiles(id)` tanpa `ON DELETE`, sehingga memblokir fungsi penghapusan akun (`execute_account_deletion_db_cleanup`).
5. **Dual-Model Legacy vs C2C:** Aplikasi masih mencampur status dan UI legacy COD/WhatsApp (`pending_confirmation`, `ready_for_pickup`, `AppBadge` hanya mendukung status legacy, `LegalPage` menyatakan tidak ada fitur pembayaran/hapus akun) dengan alur C2C Marketplace.

---

## 2. Kondisi Arsitektur Saat Ini

### 2.1 Stack & Layer Flutter
- **Framework & Routing:** Flutter + `go_router` ([app_router.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/router/app_router.dart)). Navigasi dibagi menjadi dua shell terpisah:
  - `MainShell` ([main_shell.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/main_shell.dart)) untuk Customer/Buyer/Seller.
  - `AdminShell` ([admin_shell.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/presentation/widgets/admin_shell.dart)) dengan sidebar/rail/drawer khusus Admin.
- **State Management:** `flutter_riverpod` (`NotifierProvider`, `AsyncNotifierProvider`, `FutureProvider`, `StreamProvider`), dengan pengecualian modul `wishlist` yang masih menggunakan `flutter_riverpod/legacy.dart` (`ChangeNotifierProvider`).
- **Struktur Modul (`lib/features/`):**
  - `auth`, `catalog`, `wishlist`, `cart`, `profile`, `report`, `onboarding`, `splash`, `legal`
  - `product`, `my_products`, `seller`
  - `order` (checkout, payment, my_orders, order_detail, seller_shipment)
  - `chat` (chat list, chat room, notifications)
  - `admin` (dashboard, products, orders, disputes, payouts, users, categories, reports, logs)

### 2.2 Backend & Konfigurasi
- **Database:** PostgreSQL Supabase (24 tabel `public`, 20 fungsi/RPC, 5 trigger, 3 storage bucket: `avatars`, `products`, `evidence`).
- **Edge Functions:** 3 folder di `supabase/functions/` (`create-payment`, `payment-webhook`, `delete-account`), namun baru `delete-account` yang aktif di remote Supabase.
- **Konfigurasi Environment:**
  - `PublicReleaseConfig` ([public_release_config.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/config/public_release_config.dart)) sudah memakai `--dart-define` (`String.fromEnvironment`).
  - `SupabaseConfig` ([supabase_config.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/config/supabase_config.dart#L9-L11)), Google `serverClientId` ([auth_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/data/auth_repository.dart#L53)), dan nomor WhatsApp admin ([app_constants.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/constants/app_constants.dart#L117)) masih hardcoded (belum terpisah antara dev/staging dan production).

### 2.3 Baseline Hasil Pengujian Saat Ini
- `dart analyze lib test`: **0 error, 0 warning**, 100 notice `info` (`deprecated_member_use` untuk `package:flutter/material.dart` di Flutter 3.47+).
- `flutter test --reporter compact`: **77/77 unit & widget tests passed** (catatan: mayoritas masih menguji model, validator, wishlist, admin separation, dan catalog UI; belum ada integration test untuk checkout, payment webhook, dispute, dan payout).

---

## 3. Inventaris Fitur yang Sudah Berfungsi

| Domain | Fitur | Bukti Implementasi |
| :--- | :--- | :--- |
| **Auth & Akun** | Registrasi, Login email/password, Google Sign-In, Logout, Hapus Akun (`delete-account`) | [auth_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/data/auth_repository.dart), `supabase/functions/delete-account/index.ts` |
| **Katalog & Eksplorasi** | Feed produk ter-approve, kategori, quick filter, filter sheet, search debounce 400ms | [home_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/presentation/home_page.dart), [explore_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/presentation/explore_page.dart) |
| **Wishlist** | Tambah/hapus item ke `wishlist_items`, sinkronisasi `WishlistPage` | [wishlist_provider.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/wishlist/wishlist_provider.dart), [wishlist_widgets.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/wishlist/wishlist_widgets.dart) |
| **Keranjang & Checkout** | Grouping per seller, pilih item, RPC `checkout_cart_or_items` (row lock & idempotency key) | [cart_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/cart/presentation/cart_page.dart), [checkout_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/checkout_page.dart) |
| **Produk Seller** | Tambah produk (1–5 foto + fallback kompresi), Hapus produk + cleanup storage | [add_product_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/product/presentation/add_product_page.dart), [product_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/product/data/product_repository.dart) |
| **Order & Shipping** | Proses order (`seller_process_order`), upload bukti & resi (`seller_submit_shipment`), konfirmasi terima (`buyer_confirm_delivery`), buka sengketa (`buyer_open_dispute`) | [order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart), [seller_shipment_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/seller_shipment_page.dart) |
| **Chat Realtime** | Ruang chat produk realtime (`messages` + `notifications` di `supabase_realtime`), konteks produk, mark read | [chat_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/chat/data/chat_repository.dart), [chat_pages.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/chat/presentation/chat_pages.dart) |
| **Wallet & Payout** | Lihat saldo pending/available, ledger `wallet_transactions`, ajukan payout (`request_seller_payout`) | [seller_pages.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/seller/presentation/seller_pages.dart), [seller_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/seller/data/seller_repository.dart) |
| **Admin Operasional** | Moderasi produk, manajemen user (`suspend/activate`), moderasi laporan, resolusi sengketa, proses payout, audit log | `lib/features/admin/presentation/*`, [admin_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/data/admin_repository.dart) |

---

## 4. Fitur yang Belum Berfungsi / Parsial / Belum Ada

1. **Payment Gateway Live (`create-payment` & `payment-webhook`):** Belum ter-deploy di Supabase remote (`list_edge_functions` hanya menampilkan `delete-account`).
2. **Auto-Expire Payment & Auto-Complete Order:** Belum ada background job/cron untuk membatalkan pesanan `pending_payment` yang kadaluarsa maupun menyelesaikan pesanan `delivered` setelah `inspection_deadline_at` (2 hari) habis.
3. **Pagination Katalog & Admin:** `catalogProductsProvider` hanya mengambil 20 item pertama tanpa *load more*; `AdminOrdersPage` dibatasi `.limit(100)` dan `AdminLogsPage` `.limit(50)` tanpa pagination.
4. **Manajemen Seller di Admin:** Tidak ada halaman/aksi admin untuk meninjau/menonaktifkan `seller_profiles` maupun mengaudit `seller_wallets`.
5. **Mode Switching & Dashboard Seller Khusus:** Belum ada dashboard seller terpadu maupun switch mode eksplisit; menu penjual hanya berupa 3 link di `ProfilePage` ([profile_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/profile/presentation/profile_page.dart#L626-L649)).
6. **Edit Foto Produk & Hide Produk:** `EditProductPage` ([edit_product_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/product/presentation/edit_product_page.dart)) belum mendukung edit/tambah/hapus foto; `MyProductsPage` memiliki tab `hidden` tetapi belum ada tombol menyembunyikan produk.
7. **Chat List & Notifications Realtime + Unread Badge:** `conversationsProvider` dan `notificationsProvider` masih `FutureProvider` (manual refresh); belum ada badge jumlah pesan/notifikasi belum dibaca di `HomePage` dan `ProfilePage`.
8. **Sinkronisasi Blokir Penjual Server-Side:** Fitur blokir penjual hanya tersimpan di `SharedPreferences` lokal ([blocked_users_store.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/report/data/blocked_users_store.dart)).
9. **Tracking Kurir Otomatis:** Belum ada integrasi API tracking kurir eksternal; status pengiriman bergantung pada input manual.

---

## 5. Daftar Bug Berdasarkan Prioritas

### P0 — Critical (Keamanan, Finansial, Data Corruption)

| ID | Lokasi | Deskripsi & Akar Masalah | Dampak | Rekomendasi Perbaikan |
| :--- | :--- | :--- | :--- | :--- |
| **AUD-P0-01** | `supabase/functions/create-payment`, `payment-webhook` (Remote Supabase) | **Edge Functions pembayaran belum ter-deploy.** Hasil `list_edge_functions` hanya menunjukkan `delete-account`. | Checkout berhenti di `pending_payment`, gateway tidak terbuka & webhook tidak masuk. | Deploy `create-payment` & `payment-webhook` beserta secret gateway (`MIDTRANS_*` / `XENDIT_*`). |
| **AUD-P0-02** | [20261207010000_c2c_marketplace_flow.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207010000_c2c_marketplace_flow.sql#L1217-L1237) (`admin_resolve_dispute`) | **Stok produk hilang permanen saat refund sengketa & multi-order payment korup.** Saat `resolved_refund`, RPC tidak mengembalikan `products.status = 'available'` & `stock_quantity = 1`, dan mengubah seluruh `payments` dengan `checkout_group_id` yang sama menjadi `'refunded'`. | Produk pre-loved terkunci `'sold'` selamanya dan pembayaran seller lain dalam 1 grup checkout ikut berstatus `'refunded'`. | Kembalikan stok produk pada refund; catat refund per-order atau dukung partial refund pada `payments`. |
| **AUD-P0-03** | [payment-webhook/index.ts](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/functions/payment-webhook/index.ts#L31-L36) | **Webhook Xendit memetakan status non-PAID/EXPIRED menjadi `failed`.** Status perantara seperti `PENDING` langsung dianggap `'failed'`, membatalkan pesanan & melepas stok prematur. | Pesanan dibatalkan padahal buyer sedang menyelesaikan pembayaran. | Abaikan/return `200` untuk status non-final (`PENDING`), hanya proses `PAID`/`SETTLED`/`EXPIRED`/`FAILED`. |
| **AUD-P0-04** | [create-payment/index.ts](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/functions/create-payment/index.ts#L46-L142) | **Double-create invoice & missing status/expiry guard.** Tidak mengecek `payment.status === 'pending'`, tidak mengecek `expires_at`, dan tidak me-reuse `payment_url` yang sudah ada. | Pembayaran ganda / pembuatan invoice baru untuk tagihan `paid` atau `expired`. | Validasi `status === 'pending'` & `expires_at > now()`, kembalikan `payment_url` existing jika masih valid. |
| **AUD-P0-05** | [20261207010000_c2c_marketplace_flow.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207010000_c2c_marketplace_flow.sql#L989-L991), [order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart#L706-L717) | **Seller dapat menandai paket "Tiba di Tujuan" sepihak.** `mark_order_delivered` mengizinkan `seller_id` mengubah status ke `delivered` tanpa bukti POD wajib dan memicu timer 2 hari. | Seller bisa memanipulasi status tiba sebelum barang sampai ke buyer. | Batasi `mark_order_delivered` hanya untuk `admin` / `service_role` / `buyer` (atau wajibkan bukti POD terverifikasi). |

### P1 — High (Alur Utama Gagal / Integritas Data / Macet)

| ID | Lokasi | Deskripsi & Akar Masalah | Dampak | Rekomendasi Perbaikan |
| :--- | :--- | :--- | :--- | :--- |
| **AUD-P1-01** | [20261207010000_c2c_marketplace_flow.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207010000_c2c_marketplace_flow.sql#L179-L472), [20261201020000_account_deletion_infrastructure.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261201020000_account_deletion_infrastructure.sql#L133) | **FK ke `profiles(id)` tanpa `ON DELETE` memblokir hapus akun.** 7 kolom (`shipment_evidence.uploaded_by`, `delivery_confirmations.confirmed_by`, `order_disputes.*`, `order_timeline.actor_id`, `payout_requests.processed_by`) merujuk `profiles(id)` tanpa `ON DELETE SET NULL`. | `execute_account_deletion_db_cleanup` gagal FK violation jika user pernah bertransaksi / admin pernah memproses tiket. | Ubah seluruh FK non-ledger tersebut menjadi `ON DELETE SET NULL` (nullable). |
| **AUD-P1-02** | [order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart#L627), Backend Cron | **Pesanan & stok macet di `pending_payment`.** Tidak ada tombol batal untuk `pending_payment` dan tidak ada cron auto-expire jika webhook tidak datang. | Produk terkunci `'sold'` selamanya saat buyer meninggalkan pembayaran. | Tambahkan aksi batal untuk `pending_payment` dan `pg_cron`/Edge Function auto-expire. |
| **AUD-P1-03** | [20261207010000_c2c_marketplace_flow.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207010000_c2c_marketplace_flow.sql#L982) | **Dana penjual macet di `pending_balance`.** `inspection_deadline_at` diset `now() + 2 days`, namun belum ada scheduled job untuk auto-complete saat buyer tidak mengonfirmasi. | Saldo seller tertahan tanpa batas waktu. | Buat `pg_cron` job yang memanggil auto-complete jika `delivered` melewati `inspection_deadline_at` tanpa dispute aktif. |
| **AUD-P1-04** | [20261207010000_c2c_marketplace_flow.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207010000_c2c_marketplace_flow.sql#L1084-L1095) | **`buyer_confirm_delivery` silent fail jika `seller_wallets` belum ada & `greatest(0, ...)` menutupi defisit saldo.** | Order menjadi `completed` dan ledger `wallet_transactions` tercatat, namun `available_balance` seller tetap 0. | Lakukan `INSERT ... ON CONFLICT DO NOTHING` ke `seller_wallets` sebelum `UPDATE`, dan validasi kecukupan `pending_balance` tanpa `greatest(0, ...)`. |
| **AUD-P1-05** | [admin_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/data/admin_repository.dart#L251-L257) | **`saveCategory` tidak mengirim field `slug` & `updated_at` ke Supabase.** | Perubahan/pembuatan `slug` kategori di UI Admin tidak pernah tersimpan di database. | Sertakan `'slug': category.slug` dan `'updated_at'` pada payload upsert `saveCategory`. |
| **AUD-P1-06** | [admin_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/data/admin_repository.dart#L153-L346) | **Mutasi Admin & insert `admin_logs` tidak atomik.** Dilakukan dalam 2 request terpisah dari client. | Mutasi data dapat berhasil tanpa jejak audit log jika request kedua gagal. | Pindahkan mutasi admin + pencatatan `admin_logs` ke PostgreSQL RPC atau trigger. |
| **AUD-P1-07** | [20261207010000_c2c_marketplace_flow.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207010000_c2c_marketplace_flow.sql#L568,L615-L686) | **Checkout tidak memvalidasi `seller.account_status = 'active'` dan hardcode ongkir `15000`.** | Produk milik seller yang sudah ditangguhkan tetap bisa dibeli; biaya kirim tidak sesuai kurir/alamat. | Validasi `seller_profiles`/`profiles.account_status = 'active'` saat checkout; hitung ongkir secara konsisten di server. |
| **AUD-P1-08** | [forgot_password_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/presentation/forgot_password_page.dart#L33-L42), [report_provider.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/report/providers/report_provider.dart#L20-L23) | **False success di Lupa Sandi & Laporan Pelanggaran.** `ForgotPasswordPage` tidak mengecek `authControllerProvider.hasError`; `ReportController.submitReport` menelan error di `AsyncValue.guard`. | User mendapat pesan "Berhasil" padahal request ke Supabase gagal. | Cek `state.hasError` atau rethrow exception dari controller agar UI menampilkan pesan error asli. |
| **AUD-P1-09** | [cart_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/cart/data/cart_repository.dart#L67) | **Crash keranjang jika produk terhapus/ter-suspend.** `map['products'] as Map` memaksa non-null. | Seluruh halaman keranjang gagal dimuat (`TypeError`) jika ada 1 item yang produknya hilang/tersembunyi. | Skip item dengan `products == null` secara aman dan tampilkan notifikasi item tidak tersedia. |
| **AUD-P1-10** | [auth_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/data/auth_repository.dart#L329) | **Ketidakcocokan kolom `is_banned` vs `account_status`.** Fallback upsert menulis `'is_banned': false`, padahal tabel `profiles` menggunakan `'account_status'`. | Fallback pembuatan profil berpotensi gagal dengan error kolom tidak ditemukan. | Ganti ke `'account_status': 'active'`. |
| **AUD-P1-11** | [delete-account/index.ts](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/functions/delete-account/index.ts#L121) | **Preflight `delete-account` memblokir status final `rejected` dan `refunded`.** | User yang hanya punya riwayat order ditolak/di-refund tidak pernah bisa menghapus akunnya. | Tambahkan `rejected` dan `refunded` ke daftar status yang dikecualikan. |
| **AUD-P1-12** | [seller_shipment_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/seller_shipment_page.dart#L29), [my_products_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/my_products/presentation/my_products_page.dart#L52-L91) | **SellerShipmentPage hardcode kurir `'JNE'` & `MyProductsPage` tanpa `try-catch`.** | Kurir pilihan pembeli tertimpa `'JNE'`; error hapus/ubah status produk menjadi unhandled exception. | Inisialisasi kurir dari `order.courier` dan bungkus aksi controller dengan `try-catch`. |
| **AUD-P1-13** | Live Supabase (`list_migrations`) | **Migration history tidak sinkron.** Baru 1 dari 4 file migrasi tercatat di remote `schema_migrations`. | Risiko konflik/gagal saat menjalankan `supabase db push` atau CI/CD migration. | Sinkronkan `supabase migration repair` terhadap migrasi yang sudah diterapkan. |

### P2 — Medium (Inkonsistensi Fungsional, State, Navigasi, Error Handling)

- **AUD-P2-01:** `AppBadge` ([app_badge.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/app_badge.dart#L119-L150)) belum menangani 7 status C2C (`pending_payment`, `paid`, `processing`, `shipped`, `delivered`, `disputed`, `refunded`) dan merender raw snake_case.
- **AUD-P2-02:** `OrderDetailPage` ([order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart#L589,L613-L623)) hardcode label `'Pembayaran: Kesepakatan Langsung / COD'` dan tombol `Bayar Sekarang` tidak punya `try/catch`.
- **AUD-P2-03:** `OrderRepository.checkoutItems` ([order_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/data/order_repository.dart#L301-L315)) menghapus `cart_items` lagi di client setelah RPC sukses; rawan error palsu setelah order terbuat.
- **AUD-P2-04:** Orphan file di Storage bucket `products` & `evidence` jika RPC `createProduct`, `seller_submit_shipment`, atau `buyer_open_dispute` gagal setelah upload file.
- **AUD-P2-05:** `AdminDashboardPage` ([admin_dashboard_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/presentation/admin_dashboard_page.dart#L24)) me-watch `adminProductsProvider` yang terikat filter `AdminProductsPage`, sehingga panel pending di dashboard ikut kosong jika filter diubah.
- **AUD-P2-06:** `AdminLogsPage` ([admin_logs_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/presentation/admin_logs_page.dart#L55-L81)) belum punya chip filter `'order'` & `'payout'`, serta dibatasi 50 log.
- **AUD-P2-07:** `AppRouter` ([app_router.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/router/app_router.dart#L68-L110)): tidak mengecek `authState.isLoading` sebelum redirect ke `/login`; rute `/seller/*` tidak mengecek profil seller; `ProductDetailPage` tidak memblokir role `admin` pada `_handleAddToCart` dan `_handleInAppChat`.
- **AUD-P2-08:** `ChatRoomPage.build()` memanggil `_scrollToBottom()` di dalam `build()` ([chat_pages.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/chat/presentation/chat_pages.dart#L293)), menarik pengguna ke bawah setiap rebuild; `conversationsProvider` & `notificationsProvider` belum realtime/autoDispose.
- **AUD-P2-09:** `LateInitializationError` risk pada `AuthController`, `ProfileController`, `ReportController` karena pola `late final` di `AsyncNotifier.build()`.
- **AUD-P2-10:** `ProfilePage.build()` memutasi `TextEditingController.text` langsung saat build ([profile_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/profile/presentation/profile_page.dart#L423)); `BlockedUsersNotifier.build()` memicu flicker kosong via `Future.microtask`.
- **AUD-P2-11:** `ExplorePage` ([explore_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/presentation/explore_page.dart#L191)) menampilkan UUID kategori di active filter chip; `WishlistLink` tidak memfilter produk seller yang diblokir.
- **AUD-P2-12:** `EditProductPage` ([edit_product_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/product/presentation/edit_product_page.dart#L133)) selalu mengirim `isContentChanged: true` dan belum mendukung edit foto.

### P3 — Low (UX Minor, Duplikasi, Dead Code, Optimasi DB)

- **AUD-P3-01:** `LegalPage` ([legal_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/legal/presentation/legal_page.dart#L78-L100)) masih memuat copy lama (menyatakan tidak ada hapus akun dan transaksi hanya via WhatsApp).
- **AUD-P3-02:** Dead code / unused: `AppRoutes.register`, `OrderConfirmationSheet` (legacy COD), `shipments.status` (`preparing`, `in_transit`), `order_disputes.status` (`under_review`, `rejected`), `orders.status` (`refunded` tidak diset saat refund), dan `Order.fromMap` fallback `DateTime.now()`.
- **AUD-P3-03:** `SellerSetupPage` & `SellerWalletPage._promptPayout` kurang validasi form lengkap (nomor rekening, nominal minimum, dispose `TextEditingController`).
- **AUD-P3-04:** Database Performance Advisors: 21 foreign key belum terindeks, 23 policy RLS belum membungkus `auth.uid()` dengan `(select auth.uid())`, dan 6 `multiple_permissive_policies` pada `orders`, `products`, `product_images`, `profiles`.

---

## 6. Analisis Alur Buyer

1. **Registrasi & Login:** Berjalan baik, namun `AppRoutes.register` menjadi dead route karena tab registrasi digabung di `LoginPage`; `ForgotPasswordPage` rentan false-success.
2. **Beranda, Eksplorasi, Detail Produk:** Berjalan lancar, tetapi pagination berhenti di 20 item pertama, active filter chip menampilkan UUID kategori, dan seller yang diblokir hanya difilter lokal di client.
3. **Wishlist & Keranjang:** Wishlist memakai `ChangeNotifierProvider` legacy; badge wishlist tidak sinkron dengan filter blokir seller; keranjang crash jika salah satu produk dihapus/disembunyikan (`map['products'] as Map`).
4. **Checkout & Pembayaran:** Checkout sudah atomik via RPC, namun ongkir masih flat hardcode `15000`/item di backend, tidak ada tombol batalkan `pending_payment`, dan Edge Function pembayaran belum ter-deploy.
5. **Tracking, Penerimaan, Komplain, Profil:** `AppBadge` belum mendukung status C2C; label metode bayar hardcoded COD; `ProfilePage` stuck loading jika `profileAsync` bernilai `data(null)`.

---

## 7. Analisis Alur Seller

1. **Aktivasi & Profil Toko:** `SellerSetupPage` tersedia, namun tidak wajib diisi sebelum unggah produk (`AddProductPage` hanya mengecek `sellerContactProvider` / WhatsApp). Tidak ada dashboard seller khusus maupun mode switcher yang eksplisit.
2. **Produk & Stok:** `AddProductPage` mendukung 1–5 foto + kompresi aman, namun berisiko meninggalkan file yatim jika `createProduct` gagal. `EditProductPage` belum bisa mengubah foto dan selalu memicu moderasi ulang. Tidak ada manajemen stok kuantitas (model 1 unit per listing).
3. **Pesanan, Kemas & Pengiriman:** `SellerShipmentPage` wajib 3 bukti foto + resi, tetapi selalu menimpa kurir pilihan pembeli menjadi `'JNE'`. Seller juga keliru diberi izin menandai status `delivered` sendiri.
4. **Pendapatan & Payout:** `SellerWalletPage` sudah terhubung ke `seller_wallets`, `wallet_transactions`, dan `request_seller_payout`, tetapi validasi input nominal & rekening di dialog masih minim, dan dana berisiko tertahan jika buyer tidak kunjung klik konfirmasi terima.

---

## 8. Analisis Alur Admin

1. **Pemisahan Navigasi:** `AdminShell` sudah terpisah penuh (Desktop Sidebar, Tablet Rail, Mobile Drawer tanpa bottom navigation bar).
2. **Dashboard & Moderasi:** Dashboard masih memakai metrik legacy (produk & laporan) dan panel produknya terpengaruh filter `AdminProductsPage`. Moderasi produk, user, laporan, sengketa, dan payout sudah berjalan.
3. **Celah Operasional:** Belum ada halaman manajemen Seller (`seller_profiles`, `seller_wallets`), belum ada tab monitoring khusus `payments` & `shipments`, `saveCategory` menghilangkan `slug`, `admin_logs` tidak atomik dengan mutasi lama dan filter log belum mencakup `'order'` & `'payout'`.

---

## 9. Transaction Flow Diagram

Ringkasan state aktual C2C Marketplace (`orders.status` di [20261207010000_c2c_marketplace_flow.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207010000_c2c_marketplace_flow.sql)):

```mermaid
flowchart LR
  P["Product: available"] -->|checkout_cart_or_items| PP["pending_payment (produk: sold)"]
  PP -->|webhook: paid| PD["paid (pending_balance +)"]
  PP -->|webhook: failed/expired| CN1["cancelled (produk: available)"]
  PD -->|seller_process_order| PR["processing"]
  PD -->|"seller_submit_shipment (BYPASS!)"| SH["shipped"]
  PR -->|seller_submit_shipment| SH
  SH -->|"mark_order_delivered (seller/admin/buyer)"| DL["delivered (deadline +2d)"]
  DL -->|buyer_confirm_delivery| CM["completed (available_balance +)"]
  DL -->|buyer_open_dispute| DP["disputed"]
  DP -->|admin: resolved_release| CM
  DP -->|"admin: resolved_refund"| CN2["cancelled (BUG: produk tetap sold!)"]
```

Detail lengkap 19 langkah, seluruh lifecycle (`orders`, `payments`, `shipments`, `disputes`, `payouts`), dan perbandingan alur aktual vs usulan perbaikan tersedia di [LOOPIN_TRANSACTION_FLOW.md](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/docs/audit/LOOPIN_TRANSACTION_FLOW.md).

---

## 10. Database dan Supabase Audit

- **RLS Status:** Seluruh 24 tabel `public` mengaktifkan RLS (`relrowsecurity = true`).
- **Storage Buckets:** `avatars` (public, 5MB), `products` (public, 5MB), `evidence` (private, 5MB, signed URL untuk partisipan & admin).
- **Realtime Publication:** `categories`, `messages`, `notifications`, `orders`, `products`, `profiles` aktif di `supabase_realtime`.
- **Integritas & Concurrency:**
  - Row locking terurut (`ORDER BY id FOR UPDATE`) sudah diterapkan pada `checkout_cart_or_items`, mencegah race condition dua pembeli checkout produk yang sama.
  - Idempotency key sudah ada di `payments` dan `process_payment_webhook`.
  - **Celah Kritis:** FK `profiles(id)` tanpa `ON DELETE` pada 7 tabel baru memblokir hapus akun; `admin_resolve_dispute` tidak mengembalikan stok produk & merusak status grup `payments`; `buyer_confirm_delivery` dapat silent-fail jika row `seller_wallets` belum ada.
- **Advisors Keamanan & Performa:**
  - 5 fungsi trigger belum mengeset `SET search_path`.
  - `create_marketplace_order` dan `update_order_status` (`SECURITY DEFINER`) masih memiliki privilege `EXECUTE` untuk `anon`.
  - `auth_leaked_password_protection` masih nonaktif.
  - 21 foreign key tanpa index dan 23 policy RLS belum memakai `(select auth.uid())`.

---

## 11. Security Audit

1. **Privilege RPC (`SECURITY DEFINER`):** `process_payment_webhook`, `admin_process_payout`, dan `admin_resolve_dispute` sudah aman dari akses `anon`, serta `process_payment_webhook` terkunci hanya untuk `service_role`. Namun `create_marketplace_order` dan `update_order_status` masih dapat dipanggil oleh `anon` via REST `/rpc` (sebaiknya di-REVOKE dari `anon` meski ada pengecekan internal).
2. **Bypass Status oleh Seller:** Seller dapat memanggil `mark_order_delivered` tanpa POD (`AUD-P0-05`) dan melewati `processing` langsung ke `shipped`.
3. **Pembatasan Admin di Rute Customer:** `AdminShell` & `app_router` sudah memblokir customer masuk `/admin/*`, tetapi di `ProductDetailPage`, admin masih bisa memanggil `_handleAddToCart` dan `_handleInAppChat` jika membuka `/product/:id`.
4. **Kebocoran Data / Otorisasi Klien:** `markNotificationRead` hanya memfilter `id` tanpa `user_id` di query client (bergantung pada RLS); `getOrCreateConversation` tidak memblokir chat dengan diri sendiri (`buyerId == sellerId`).
5. **Hardcoded Client Config & Secret Hygiene:** Tidak ada `service_role` key atau secret gateway di client Flutter. Namun `SupabaseConfig` masih hardcode URL & publishable key tanpa `--dart-define`.

---

## 12. UI/UX Audit

- **Inkonsistensi Status:** `AppBadge` merender status C2C sebagai teks mentah (`pending_payment`, `disputed`, dll.). `OrderDetailPage` tetap menampilkan label `'Pembayaran: Kesepakatan Langsung / COD'` untuk semua order.
- **Feedback & Error State:** False success di `ForgotPasswordPage` dan `ReportPage`; unhandled async error di `MyProductsPage`, `CartPage`, `NotificationsPage`, dan tombol `Bayar Sekarang`; validasi kosong di dialog `AdminDisputesPage` dan `AdminReportsPage` diam saja tanpa pesan error.
- **Navigasi & Context:** `ProfilePage` terjebak `LoadingView` jika profil null; `ExplorePage` menampilkan UUID kategori di filter chip; `ChatRoomPage` memaksa scroll ke bawah setiap rebuild; `ProductDetailPage` menampilkan menu "Laporkan Produk" kepada pemilik produk sendiri.

---

## 13. Edge Case Analysis

| Skenario Edge Case | Perilaku Aktual | Perilaku Seharusnya |
| :--- | :--- | :--- |
| **2 pembeli checkout produk sama** | Aman: `FOR UPDATE` terurut di `checkout_cart_or_items` menolak pembeli kedua. | Pertahankan; pastikan UI menampilkan pesan ramah bahwa produk baru saja terjual. |
| **Pembeli tinggalkan halaman bayar** | Macet di `pending_payment` & produk tetap `sold` (kecuali ada webhook expired). | Sediakan tombol "Batalkan Pesanan" + cron auto-expire yang melepas stok. |
| **Bayar berhasil tapi aplikasi terputus** | Webhook tetap memperbarui DB via `process_payment_webhook`; status terupdate saat buka ulang. | Tambahkan polling/realtime listener di `PaymentPage` dan verifikasi status saat resume. |
| **Webhook diterima dua kali** | Aman: `process_payment_webhook` punya guard status final (`paid`/`refunded`). | Pertahankan; tambahkan verifikasi nominal `gross_amount` di Edge Function. |
| **Penjual tidak mengirim barang** | Belum ada batas waktu kirim otomatis (*auto-cancel SLA*). | Tambahkan `ship_by_deadline` (mis. 2x24 jam) + auto-cancel & auto-refund ke buyer. |
| **Nomor resi salah / tracking macet** | Tidak ada validasi API kurir; status tetap `shipped` sampai ditandai tiba. | Tambahkan validasi format resi / tracking webhook atau eskalasi sengketa. |
| **Kurir/seller klik delivered padahal belum sampai** | Seller saat ini BISA klik `mark_order_delivered` sendiri tanpa bukti POD. | Cabut akses `mark_order_delivered` dari seller; wajibkan POD valid & beri buyer hak dispute. |
| **Pembeli komplain & admin refund** | Order jadi `cancelled`, **tetapi produk tetap `sold` & payment grup ikut `refunded`**. | Kembalikan produk ke `available`, lakukan refund spesifik per-order, dan catat ledger refund. |
| **Akun diblokir/dihapus saat transaksi aktif** | Penghapusan akun diblokir preflight untuk order aktif, tapi FK `profiles(id)` tanpa `ON DELETE` menggagalkan user yang pernah selesai transaksi. | Izinkan hapus akun setelah tidak ada order aktif; ubah FK non-ledger ke `ON DELETE SET NULL`. |
| **Produk dihapus saat dipesan** | DB FK `orders.product_id` `ON DELETE SET NULL` menjaga record order; **tetapi** `CartRepository` crash jika produk di keranjang null. | Tolak penghapusan produk oleh seller jika ada order aktif (`pending_payment`..`disputed`); handle `null` di keranjang. |

---

## 14. Root Cause Analysis (Terbukti vs Dugaan)

### Terbukti dari Bukti Kode & Database
1. **Deploy Gap:** `create-payment` & `payment-webhook` belum ter-deploy di remote Supabase (`list_edge_functions`).
2. **Logic Bug SQL:** `admin_resolve_dispute` salah melakukan `WHERE checkout_group_id = ...` pada `payments` dan lupa mereset `products`; `mark_order_delivered` membuka akses untuk `seller_id`; 7 FK ke `profiles(id)` tidak memiliki `ON DELETE SET NULL`; `buyer_confirm_delivery` tidak menginisialisasi `seller_wallets`.
3. **Logic Bug Edge Function:** `payment-webhook` memetakan status Xendit non-PAID/EXPIRED ke `'failed'`; `create-payment` tidak cek status/expiry.
4. **UI/Provider Bug:** `AppBadge` tidak memetakan status C2C; `SellerShipmentPage` hardcode `'JNE'`; `saveCategory` mengabaikan `slug`; `ReportController` menelan error; `CartRepository` unsafe cast `Map`.

### Dugaan / Perlu Investigasi Lanjutan
1. **Perilaku Gateway Live (Midtrans/Xendit):** Belum terverifikasi end-to-end karena Edge Functions belum ter-deploy dan secret gateway belum diuji dengan sandbox webhook nyata.
2. **Baseline Schema Tabel Lama:** Definisi DDL awal `profiles`, `products`, `orders`, `categories`, `reports`, `admin_logs` tidak berada di folder `supabase/migrations/` lokal (hanya di remote baseline).

---

## 15. Rekomendasi Perbaikan

1. **Fase 0 — Stabilisasi Kritis (P0):** Perbaiki SQL RPC (`admin_resolve_dispute`, `mark_order_delivered`, `buyer_confirm_delivery`), perbaiki logic `create-payment` & `payment-webhook`, lalu deploy kedua Edge Function ke Supabase.
2. **Fase 1 — Integritas Transaksi & Akun (P1):** Perbaiki FK `ON DELETE SET NULL`, sinkronkan migration history, tambahkan pembatalan `pending_payment` + cron auto-expire & auto-complete, perbaiki bug `saveCategory`, `SellerShipmentPage`, `CartRepository`, `ForgotPasswordPage`, dan `ReportPage`.
3. **Fase 2 — Sinkronisasi UI/UX & Role Separation (P2):** Update `AppBadge` & label pembayaran di `OrderDetailPage`, perbaiki bug provider (`AdminDashboardPage`, `ChatRoomPage`, `ExplorePage`), tambahkan manajemen Seller di Admin dan edit foto di `EditProductPage`.
4. **Fase 3 — Pengujian & Hardening (P3):** Tambahkan integration test untuk alur C2C, perbaiki 21 unindexed FK & 23 `auth_rls_initplan`, serta pisahkan config environment via `--dart-define`.

Rincian langkah berurutan, dependensi, dan kriteria penerimaan tersedia pada [LOOPIN_FIX_ROADMAP.md](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/docs/audit/LOOPIN_FIX_ROADMAP.md).

---

## 16. Daftar Risiko yang Masih Belum Terverifikasi

1. Pengujian transaksi riil dengan **sandbox Midtrans / Xendit** (belum bisa dijalankan sebelum `create-payment` & `payment-webhook` di-deploy dengan API keys sandbox).
2. Perilaku `pg_cron` / scheduled Edge Function untuk auto-expire & auto-complete di tier Supabase saat ini.
3. Konsistensi penuh DDL tabel legacy (`profiles`, `products`, `orders`) terhadap baseline schema remote karena file migrasi awal tidak ada di repository lokal.
4. Uji beban (*concurrency test*) pada checkout multi-user dan upload banyak foto secara bersamaan di perangkat Android kelas menengah.
