# Inventaris Kesiapan Google Play & Data Safety — Loopin

Dokumen ini disusun berdasarkan audit kode aktual di repository Loopin per **1 Desember 2026**.

---

## 1. Inventaris Data Safety (Sesuai Implementasi Aktual)

> **Catatan:** Jangan mengisi form Data Safety di Google Play Console sebelum mekanisme penghapusan akun permanen & URL publik resmi aktif dan terverifikasi.

### A. Data yang Dikumpulkan & Diproses
| Kategori Google Play | Data Aktual di Loopin | Tujuan Pengumpulan | Opsional / Wajib | Terenkripsi in-transit | Dapat Dihapus User |
|---|---|---|---|---|---|
| Personal info — Name | Nama lengkap (`profiles.full_name`) | Manajemen akun, tampilan profil penjual | Wajib | Ya (HTTPS/TLS) | Belum aktif (menunggu backend hapus akun) |
| Personal info — Email address | Email (`auth.users.email`, `profiles.email`) | Autentikasi, pemulihan kata sandi | Wajib | Ya (HTTPS/TLS) | Belum aktif |
| Personal info — User IDs | UUID akun (`auth.users.id`) | Identifikasi akun, relasi listing/wishlist/order | Wajib (otomatis) | Ya (HTTPS/TLS) | Belum aktif |
| Personal info — Phone number | Nomor WhatsApp (`seller_contacts`) | Menghubungi penjual saat transaksi | Opsional (wajib jika menjual) | Ya (HTTPS/TLS) | Bisa dihapus/ubah di Profil |
| Personal info — Other | Kota domisili (`profiles.city`) | Informasi lokasi umum penjual di katalog | Opsional | Ya (HTTPS/TLS) | Bisa dikosongkan di Profil |
| Photos and videos — Photos | Foto profil (`avatars/`) & foto produk (`products/`) | Tampilan katalog & identitas profil | Opsional / Wajib saat listing | Ya (HTTPS/TLS) | Foto profil dapat dihapus; listing dapat dihapus jika belum ada order |
| App activity / User content | Listing pakaian, wishlist, laporan penyalahgunaan, catatan pesanan | Fungsi inti marketplace discovery & moderasi UGC | Sesuai interaksi | Ya (HTTPS/TLS) | Sebagian (wishlist, hapus listing non-order) |

### B. SDK & Layanan Pihak Ketiga
- **Supabase (`supabase_flutter`)**: Pemroses backend (Auth, PostgreSQL, Storage).
- **Google Sign-In (`google_sign_in`)**: Autentikasi OAuth opsional.
- **WhatsApp (`url_launcher` ke `wa.me`)**: Membuka aplikasi eksternal WhatsApp untuk komunikasi pembeli-penjual atas inisiatif pengguna.
- **Tidak ditemukan** SDK iklan (AdMob/Ads) maupun SDK analytics/crashlytics pihak ketiga di `pubspec.yaml`.

---

## 2. Checklist Kepatuhan Kebijakan Google Play

| Kebijakan | Referensi Resmi | Status Saat Ini |
|---|---|---|
| **Target API Level** | [Target API](https://support.google.com/googleplay/android-developer/answer/11926878) | `flutter.targetSdkVersion` menargetkan API 36 pada build saat ini |
| **16 KB Page Size** | [16 KB Page Sizes](https://developer.android.com/guide/practices/page-sizes) | Statis: `.so` arm64-v8a & x86_64 aligned `0x4000`/`0x10000`. Runtime: **Belum terverifikasi** (perlu emulator/perangkat 16 KB) |
| **Account Deletion** | [Account Deletion](https://support.google.com/googleplay/android-developer/answer/13327111) | **BLOCKED**: Backend hapus akun permanen & web URL `/delete-account` belum aktif |
| **User-Generated Content (UGC)** | Developer Program Policy | Listing publik dimoderasi admin; fitur lapor produk/pengguna tersedia; fitur **Blokir Penjual** ditambahkan di aplikasi; Terms of Service tersedia. Masih perlu kontak abuse aktif pada `PublicReleaseConfig` |
| **App Signing** | Play App Signing | **BLOCKED**: `android/app/build.gradle.kts` menunggu `android/key.properties` & upload keystore |

---

## 3. Draft Play Store Listing (Sesuai Fitur Aktual)

- **App Name:** Loopin
- **Short Description (maks. 80 karakter):**  
  `Temukan & jual pakaian preloved terkurasi dengan mudah di sekitarmu.` (68 karakter)
- **Full Description:**  
  Loopin adalah platform marketplace discovery untuk menemukan dan menjual pakaian preloved terkurasi.
  
  Fitur utama yang tersedia saat ini:
  - Jelajahi katalog pakaian preloved dengan filter kategori, ukuran, kondisi, dan rentang harga.
  - Simpan pakaian favorit ke dalam Wishlist akun Anda.
  - Ajukan penjualan pakaian lengkap dengan foto, ukuran, kondisi, dan catatan detail melalui proses moderasi.
  - Catat pesanan dan hubungi penjual secara langsung melalui WhatsApp untuk negosiasi dan pengiriman mandiri.
  - Laporkan konten atau pengguna yang melanggar aturan serta blokir penjual yang tidak diinginkan.

  Catatan: Loopin berfungsi sebagai penghubung antara pembeli dan penjual dan tidak memproses pembayaran atau escrow di dalam aplikasi.
- **Ads Declaration:** Tidak mengandung iklan (No, my app does not contain ads).
- **Target Audience:** 18+ / Dewasa (karena melibatkan transaksi jual-beli dan komunikasi langsung antar pengguna via WhatsApp).
- **App Access Instructions (untuk Reviewer Google Play):**  
  Reviewer perlu diberikan akun uji non-admin (email + password) yang sudah aktif di environment yang terhubung, serta catatan bahwa fitur Admin Console hanya muncul untuk akun dengan peran `admin`.
- **Aset Visual yang Masih Perlu Disiapkan Pemilik Aplikasi:**
  - Feature graphic (`1024x500` px)
  - Screenshot ponsel (minimal 2–4 layar: Beranda/Katalog, Detail Produk, Jual Produk, Profil) bebas dari data pribadi nyata
  - Verifikasi Privacy Policy URL, Account Deletion URL, dan Support Email resmi.
