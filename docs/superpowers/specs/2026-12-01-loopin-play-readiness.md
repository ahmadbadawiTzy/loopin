# Desain Loopin untuk kesiapan Google Play

Status audit 1 Desember 2026. Supabase development diperiksa dalam mode baca. Produksi dan Play Console tidak disentuh.

## Alur dan temuan

| Alur | Saat ini | Pekerjaan lanjutan |
|---|---|---|
| Splash → Onboarding → Beranda | Carousel berada di balik flag staged rollout. Build default mencatat kunjungan | Pertahankan flag dan uji routing pada kedua mode |
| Daftar → Masuk → Profil → Keluar | Supabase Auth, email dan Google. Form dan validasi sudah ada | Uji ulang pulih sesi, kegagalan, logout dan pemulihan kata sandi. Cocokkan callback dan URL redirect recovery di development |
| Beranda → Jelajah → Detail → Wishlist | Grid V2, filter bersama, foto dan produk berasal dari Supabase. Wishlist dibatasi akun | Pertahankan alur. Uji kehilangan jaringan dan pergantian akun |
| Profil penjual → Jual → Produk Saya | Nomor kontak, validasi listing, upload foto, moderasi dan preview tersedia | Uji rol penjual, upload parsial dan penghapusan file yatim pada akun uji |
| Profil → Legal → Hapus Akun | Jalur lama menghapus profil dan keluar, tanpa menghapus Auth atau Storage. UI bisa melaporkan sukses ketika controller menyimpan error | Jalur berisiko dihentikan. Implementasikan permintaan penghapusan yang dapat dipantau dari Pengaturan Akun |
| Detail → Lapor → Admin | Mekanisme laporan dan moderasi memiliki backend | Audit blokir akun, laporan pengguna/konten, dan kontak laporan |

## Data dan otorisasi

- Development memiliki RLS aktif pada sembilan tabel publik. Kebijakan SELECT profil mengizinkan akses publik dan perizinan kolom anonim mencakup email serta alasan status. Pisahkan data profil publik dari data privat, batasi kolom publik untuk kebutuhan katalog, dan uji integrasi pembeli, penjual dan admin sebelum perubahan diterapkan.
- Pembaruan profil memiliki trigger perlindungan kolom. Perilaku trigger serta RPC sensitif perlu diverifikasi dengan akun uji. Daftar kebijakan saja tidak membuktikan isolasi.
- Bucket `avatars` dan `products` bersifat publik dengan batas 5 MiB dan jenis JPEG, PNG atau WebP. Audit operasi mutasi, rescope sebuah file berdasarkan pemilik dan path aktual, serta bedakan akses unduh publik dengan akses tulis.
- `orders` menahan penghapusan produk dan profil pembeli/penjual melalui RESTRICT. Produk, profil dan laporan juga memiliki referensi aktor moderasi yang memerlukan penanganan. Penghapusan Auth dapat memicu cascade profil, kontak, listing, gambar metadata, Wishlist, laporan milik pelapor, dan log admin. Audit dampak setiap cascade.
- Jangan meminta data pribadi aktual untuk uji otorisasi. Gunakan dua akun sintetis di development dan catatan pesanan fixture. Hindari service role di aplikasi Flutter.

## Pilihan desain penghapusan

Jalur sinkron lebih kecil, tetapi cleanup Storage dan transaksi Postgres gagal secara independen. Rekomendasi adalah permintaan tercatat dan worker yang dapat diulang, dengan penghapusan bertahap serta status yang jujur.

1. Flutter menyediakan Profil → Pengaturan → Akun → Hapus Akun Permanen. Konfirmasi menjelaskan data, dampak terhadap listing, dan pengecualian retensi yang sudah disetujui.
2. Jalur backend memverifikasi JWT lewat Supabase Auth dan memakai UID terverifikasi. Terapkan autentikasi ulang sesuai metode akun. Periksa sesi untuk tindakan sensitif. Gunakan identitas job yang unik agar retry tidak menggandakan permintaan.
3. Worker mengunci job per akun, mencegah penulisan file baru selama penghapusan, dan mencatat tahap tanpa menyalin kredensial atau PII yang tidak diperlukan. Storage dihapus melalui API, berdasarkan daftar objek dan cakupan milik akun. Kegagalan sebagian ditampilkan sebagai tertunda atau gagal.
4. Setelah aturan retensi disetujui, pertahankan hanya snapshot transaksi yang punya tujuan dan periode retensi yang disetujui. Lepas referensi identitas dengan perubahan aditif atau migrasi yang ditinjau. Bersihkan referensi moderator dan audit sesuai keputusan operator. Hapus Supabase Auth dengan Admin API setelah preflight dan cleanup. Verifikasi session refresh tidak dapat dipakai dan akses operasi sensitif dengan token tersisa ditolak.
5. Sediakan URL publik dengan formulir permintaan yang mengonfirmasi kepemilikan melalui saluran terverifikasi. Halaman memberi langkah, ruang lingkup penghapusan, pengecualian retensi dan kontak operator. Endpoint publik perlu proteksi spam, respons yang tidak mengungkap keberadaan akun, dan uji abuse defensif.
6. TDD untuk kasus anonim, akses antar-akun, login ulang, retry, upload bersamaan, ref pesanan, kegagalan Storage dan pencabutan sesi. Selesaikan uji end-to-end pada akun sintetis sebelum mengubah skema remote atau mengaktifkan fitur.

## Play Console dan Data Safety

| Item | Bukti atau pekerjaan |
|---|---|
| Account deletion in-app | Belum siap. Jalur profil yang tidak menghapus akun telah dihentikan pada source |
| Web deletion URL | Perlu domain dan operator yang dapat menerima serta memproses permintaan |
| Privacy Policy | Ada halaman Flutter. Diperlukan URL publik, kontak pemilik, detail pemrosesan, retensi dan proses hapus yang benar-benar berjalan |
| Data Safety | Inventaris awal mencakup nama, email, ID akun, kota opsional, WhatsApp penjual, foto profil dan listing, isi listing, Wishlist, laporan, dan catatan order. Verifikasi transfer ke WhatsApp, Google Sign-In, penggunaan Supabase sebagai pemroses, telemetri SDK dan kategori transaksi sebelum mengisi form |
| Permissions | APK ARM64 yang diperiksa berisi INTERNET dan permission receiver internal. Permission galeri luas tidak terlihat. Uji kembali di AAB final |
| Target API | APK ARM64 yang diperiksa menargetkan API 36. Periksa AAB final, kompatibilitas 16 KB dan perangkat Android |
| AAB dan signing | Gradle memakai debug keystore untuk konfigurasi release saat ini. AAB audit hanya untuk validasi lokal. Pemilik perlu upload key, Play App Signing, keputusan ID aplikasi dan version code sebelum pengajuan |
| Listing dan rating | Nama Loopin dan ikon resmi tersedia. Deskripsi, feature graphic, screenshot yang bebas data pribadi, kategori, rating konten, kontak pendukung, dan URL legal masih perlu disiapkan |
| UGC | Listing publik, laporan dan moderasi backend tersedia. Audit alur pelaporan pengguna serta pemblokiran, Terms, tanggapan pengelola, dan kontak abuse |

Referensi resmi: [Google Play Account Deletion](https://support.google.com/googleplay/android-developer/answer/13327111), [Developer Program Policy](https://support.google.com/googleplay/android-developer/answer/18265346), [Target API](https://support.google.com/googleplay/android-developer/answer/11926878), [Data Safety](https://support.google.com/googleplay/android-developer/answer/10787469), [Android 16 KB](https://developer.android.com/guide/practices/page-sizes), [Supabase User Management](https://supabase.com/docs/guides/auth/managing-user-data).

## Keputusan operator

Tetapkan data transaksi dan moderasi yang perlu disimpan, alasan dan periode retensinya, domain publik dan kontak yang aktif untuk privasi/penghapusan, serta identitas Android sebelum penandatanganan publik. Pengujian destructive hanya pada fixture development yang disetujui.
