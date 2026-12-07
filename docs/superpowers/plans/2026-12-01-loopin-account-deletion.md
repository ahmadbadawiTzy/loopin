# Loopin Account Deletion Implementation Plan

**Goal:** Permintaan hapus akun yang dapat dilanjutkan dengan aman dan rilis Google Play yang dapat diverifikasi.
**Architecture:** Workflow backend tepercaya, database dan Storage Supabase, status permintaan di Flutter.
**Spec:** docs/superpowers/specs/2026-12-01-loopin-play-readiness.md

## Keputusan 1 Desember 2026

Permintaan diterima walaupun ada pesanan aktif. Tahan listing dan transaksi baru serta sembunyikan listing publik. Izinkan akses terbatas untuk menangani pesanan existing. Tunda penghapusan data yang terkait sengketa terbuka. Data pribadi dibersihkan maksimal 30 hari setelah memenuhi syarat, Wishlist dihapus permanen, dan listing/foto aktif tidak lagi ditampilkan saat permintaan diterima. Masa retensi kebijakan awal adalah maksimal lima tahun untuk transaksi/sengketa ketika dasar retensi telah disahkan atau ada legal hold, dua tahun untuk moderasi/laporan, satu tahun untuk log keamanan dan audit, dan 90 hari untuk siklus backup. Kurangi atribut yang disimpan, pseudonimkan, dan batasi akses sesuai peran.

## Konflik yang ditemukan

- `profiles.account_status` hanya `active` atau `suspended`. Flutter menolak login untuk akun suspended. Gunakan penanda request terpisah sebagai kandidat agar pengguna tetap dapat mengakses pesanan existing.
- `products.status` hanya `available`, `reserved`, atau `sold`. Sembunyikan listing publik dengan aturan khusus workflow penghapusan tanpa menyalin listing menjadi status sold.
- Pesanan development berjumlah tiga dan mempunyai buyer, seller, serta product yang tidak nullable serta FK RESTRICT. Kandidat teknis adalah mempertahankan snapshot minimum pesanan, membuat referensi yang tepat nullable, mempertahankan akses pihak transaksi yang tersisa, serta uji laporan dan histori.
- Tidak ditemukan tabel sengketa tersendiri. Jangan menebak legal hold dari status order. Gunakan penahanan yang dicatat petugas hingga akhir sengketa terverifikasi.
- Trigger pelindung profil, RPC order SECURITY DEFINER dan kebijakan storage perlu ditinjau sebelum menentukan titik penahanan yang atomik untuk operasi terproteksi. Pemulihan parsial harus menganggap Storage dan database dapat gagal secara independen.

## Langkah implementasi setelah konflik diputuskan

1. Buat fixture development untuk akun, pesanan aktif/selesai, laporan, dan foto. Buat tes akses PostgreSQL sebelum migration.
2. Siapkan migration request, query status milik akun, kebijakan public listing dan guard write. Verifikasi request idempotent, penahanan aktivitas baru dan penyelesaian pesanan existing.
3. Siapkan worker dan reauth untuk metode email serta Google. Tahap penghapusan terkait retensi berjalan setelah order/hold dan snapshot diverifikasi. Tes retry, foreign key, Storage API, Auth Admin API dan sesi lama.
4. Integrasikan halaman konfirmasi dan status. Uji loading, akses hanya milik sendiri, retry dan status gagal.
5. Setelah URL, operator dan kontak terverifikasi, aktifkan origin HTTPS dan email hanya lewat konfigurasi build. Jalankan uji endpoint publik serta verifikasi penanganan permintaan yang nyata.
6. Verifikasi AAB, permissions, page-size 16 KB, staging tanpa keystore produksi dan Play App Signing dengan pemilik app. Publikasi memerlukan persetujuan eksplisit.

## Konfigurasi publik

Parameter build `LOOPIN_PUBLIC_ORIGIN`, `LOOPIN_PUBLIC_OPERATOR`, `LOOPIN_PRIVACY_EMAIL`, `LOOPIN_ACCOUNT_DELETION_EMAIL`, dan `LOOPIN_ABUSE_EMAIL` kosong secara default. Origin harus HTTPS dan melayani landing page serta `/privacy`, `/delete-account`, dan `/report-abuse`. Semua identitas dan kontak perlu dipastikan oleh operator sebelum digunakan pada build publik.
