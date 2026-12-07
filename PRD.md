# PRD — Loopin (Marketplace Pakaian Preloved)

| Item | Nilai |
|---|---|
| Nama Aplikasi | **Loopin** |
| Target Platform | **Android** (Google Play Store / AAB) |
| Tech Stack | Flutter (`^3.13.4`), Riverpod (`flutter_riverpod`), GoRouter (`go_router`), Supabase (`supabase_flutter`) |
| Bahasa & Mata Uang | Bahasa Indonesia, Rupiah (IDR) |
| Dokumen Utama | `PRD.md` (satu-satunya dokumentasi utama proyek) |

---

## 1. Product Overview

### 1.1 Deskripsi & Tujuan Produk
**Loopin** adalah aplikasi Android marketplace pakaian preloved (C2C) yang memungkinkan pengguna menjual pakaian layak pakai dan menemukan pakaian preloved terkurasi dari pengguna lain.

Tujuan utama produk:
1. Memudahkan penjual mengunggah produk pakaian lengkap dengan foto (1–5 foto), kategori, ukuran, kondisi, dan harga.
2. Memudahkan pembeli mencari, memfilter, menyimpan ke wishlist, membeli melalui alur pesanan terstruktur, serta berkomunikasi dengan penjual.
3. Memberikan kontrol moderasi produk, kategori, laporan penyalahgunaan, sengketa pesanan (*dispute*), dan status akun pengguna kepada admin langsung dari aplikasi yang sama.
4. Menjamin keamanan akses data melalui **Supabase Row Level Security (RLS)**, RPC atomik, dan validasi Storage bucket.

### 1.2 Target Pengguna & Peran (Roles)
Satu aplikasi Flutter dengan satu halaman login. Role diverifikasi dari tabel `profiles.role` di database:
- **Guest:** Dapat melihat beranda, katalog, dan detail produk publik yang disetujui (`approved`). Tidak dapat melakukan transaksi, menyimpan wishlist, atau mengakses kontak penjual.
- **User (Pembeli & Penjual):** Dapat mengelola profil, wishlist, keranjang (`cart`), checkout, pembayaran, konfirmasi penerimaan, membuka sengketa, melaporkan produk/pengguna, memblokir penjual, serta menjual produk, mengelola pengiriman, dan mengajukan pencairan dana (*payout*).
- **Admin:** Dapat memoderasi produk (`approve`, `reject`, `suspend`, `restore`), mengelola kategori, menindaklanjuti laporan & sengketa pesanan, memverifikasi pembayaran manual/aksi admin atomik, melihat statistik ringkas, serta menangguhkan/mengaktifkan akun pengguna non-admin.

---

## 2. Fitur Utama & Alur Fungsional

### 2.1 Autentikasi, Profil, & Legal (`auth`, `profile`, `onboarding`, `splash`, `legal`)
- Registrasi, login (email/password & Google Sign-In opsional), logout, dan reset kata sandi (PKCE callback `com.example.loopin://auth-callback`).
- Pengelolaan profil (`full_name`, `city`, foto profil di bucket `avatars/`, nomor WhatsApp di `seller_contacts`).
- Penghapusan akun permanen melalui infrastruktur `supabase/functions/delete-account` dan halaman web publik di `web/public_pages/`.
- Halaman Kebijakan Privasi & Syarat Penggunaan serta fitur blokir penjual (*User-Generated Content* compliance).

### 2.2 Katalog, Pencarian, Produk, & Wishlist (`catalog`, `product`, `my_products`, `wishlist`)
- Beranda dan katalog produk publik yang telah disetujui admin (`moderation_status = 'approved'`, `status = 'available'`).
- Pencarian teks, filter kategori, ukuran, kondisi pakaian, rentang harga, dan pengurutan.
- Manajemen produk penjual ("Produk Saya"): tambah produk (1–5 foto terkompresi), edit konten/foto (mengembalikan status moderasi ke `pending`), ubah status ketersediaan, atau hapus produk.
- Wishlist produk favorit user (`wishlist_items`).

### 2.3 Alur Transaksi C2C, Pengiriman, Chat, & Sengketa (`cart`, `order`, `seller`, `chat`, `report`)
- **Keranjang & Checkout:** Tambah produk ke keranjang (`cart_items`), checkout atomik via RPC (`checkout_cart_or_items`) dengan penguncian stok (`FOR UPDATE`).
- **Pembayaran:** Mendukung alur pembayaran manual (upload bukti bayar ke bucket privat `payment-proofs` / QRIS penjual `seller-qris`) serta adapter Edge Function (`create-payment` & `payment-webhook`) untuk gateway Midtrans/Xendit.
- **Pengiriman & Bukti Kemas:** Penjual memproses pesanan (`processing`), mengunggah 3 foto bukti pengemasan (`pre_pack`, `packed`, `shipping_label`) ke bucket privat `evidence`, dan mencatat ekspedisi (`JNE`, `J&T`, `SiCepat`, `AnterAja`) beserta nomor resi (`shipments`).
- **Penerimaan & Sengketa:** Pembeli mengonfirmasi penerimaan (`completed`) atau membuka sengketa (`order_disputes`) sebelum batas waktu inspeksi habis.
- **Chat & Notifikasi Realtime:** Percakapan terkait pesanan/produk melalui tabel `messages` (Supabase Realtime).
- **Pelaporan:** User dapat melaporkan produk atau pengguna yang melanggar aturan (`reports`).

### 2.4 Konsol Admin (`admin`)
- Dashboard ringkasan statistik dan daftar seluruh produk/pengguna.
- Moderasi produk, pengelolaan kategori, penanganan laporan, resolusi sengketa (`resolved_release` / `resolved_refund`), dan aksi admin atomik (`loopin_admin_action`) yang tercatat di audit log (`admin_logs`).

---

## 3. Arsitektur Teknis & Database (Supabase)

### 3.1 Struktur Modul Aplikasi (`lib/`)
- `lib/core/`: Router (`go_router`), tema, konfigurasi (`auth_callback`, `PublicReleaseConfig`), dan widget bersama (`assets/branding/loopin_logo.png`).
- `lib/features/`: `admin`, `auth`, `cart`, `catalog`, `chat`, `legal`, `my_products`, `onboarding`, `order`, `product`, `profile`, `report`, `seller`, `splash`, `wishlist`.
- State management menggunakan `flutter_riverpod`.

### 3.2 Database, Migrations, & Storage (`supabase/`)
- **Migrations:** Berada di `supabase/migrations/` (fondasi skema, `wishlist_items`, hardening RLS & Storage, infrastruktur hapus akun, alur C2C marketplace, pembayaran manual, kontrak transaksi, aksi admin atomik, penyelarasan policy, dan notifikasi/chat realtime).
- **Storage Buckets (batas 5 MB, MIME JPEG/PNG/WebP):**
  - Publik: `avatars`, `products`.
  - Privat: `evidence`, `payment-proofs`, `seller-qris`.
- **Edge Functions (`supabase/functions/`):**
  - `delete-account`: Penghapusan akun pengguna.
  - Opsional untuk payment gateway: `PAYMENT_GATEWAY_PROVIDER` (`midtrans` / `xendit`), `MIDTRANS_SERVER_KEY`, `MIDTRANS_IS_PROD`, atau `XENDIT_SECRET_KEY` + `XENDIT_CALLBACK_TOKEN`.
- **Tes SQL:** Suite regresi berada di `supabase/tests/`.

---

## 4. Kesiapan Google Play Store & Data Safety

### 4.1 Aset & Konfigurasi Rilis Android
- **Aset Aplikasi:** `assets/branding/loopin_logo.png`.
- **Aset Play Store (`play_store_assets/`):** `app_icon_512x512.png`, `feature_graphic_1024x500.png`, dan 5 screenshot (`01_beranda.png` – `05_percakapan.png`).
- **Signing & Build:** Konfigurasi Android di `android/` (`key.properties` dan `upload-keystore.jks` ter-ignore oleh Git dan wajib dijaga secara lokal).
- **Halaman Publik Web:** `web/public_pages/` untuk kebutuhan halaman publik (Privacy Policy / Account Deletion).

### 4.2 Ringkasan Data Safety & Kepatuhan Kebijakan
- **Data yang diproses:** Nama lengkap, email, UUID akun, nomor WhatsApp (`seller_contacts`), kota domisili (opsional), foto profil/produk, serta aktivitas listing/wishlist/pesanan/laporan. Seluruhnya terenkripsi *in-transit* (HTTPS/TLS).
- **SDK Pihak Ketiga:** `supabase_flutter` (backend), `google_sign_in` (OAuth opsional), `url_launcher` (buka WhatsApp eksternal `wa.me`). Tidak menggunakan SDK iklan (AdMob) maupun analytics/crashlytics pihak ketiga.
- **Target Audience & Ads:** 18+ / Dewasa; aplikasi tidak mengandung iklan.
- **Kepatuhan UGC:** Moderasi admin, fitur lapor produk/pengguna, fitur blokir penjual, serta Terms of Service tersedia di aplikasi.
