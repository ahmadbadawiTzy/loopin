# Kesiapan hosted Loopin

Audit 7 Desember 2026, WIB. Pemeriksaan project yang dikonfigurasi aplikasi dilakukan melalui MCP `supabase-loopin-dev` dengan query katalog dan agregat baca-saja. Migration, data, dan konfigurasi hosted belum diubah.

## 1. Rekonsiliasi migration

Riwayat hosted hanya mencatat `20261201081407 wishlist_items`. Tabel wishlist ada dengan kolom `user_id`, `product_id`, dan `created_at`. Versi dan isi policy serta indeks harus dicocokkan sebelum status migration lokal ditandai setara. Objek yang ditemukan di database memberi bukti tentang bentuk skema saat ini, sementara satu baris riwayat tidak membuktikan urutan perubahan lain.

| Versi lokal | Bukti hosted dan keputusan |
| --- | --- |
| `20261201000000` wishlist | Tabel ada dengan versi riwayat berbeda. Bandingkan constraint, indeks, policy, dan checksum pernyataan sebelum merekonsiliasi riwayat. |
| `20261201010000` hardening | Belum setara. View `public_profiles` tidak ada; `profiles` memiliki policy SELECT umum. Policy SELECT publik lama untuk metadata foto produk dan avatar masih aktif. Trigger yang diperiksa masih ada tanpa `search_path` tetap. |
| `20261201020000` penghapusan akun | Tabel request dan RPC cleanup tidak ada. FK order ke pembeli, penjual, dan produk masih `NOT NULL` dengan `ON DELETE RESTRICT`. Validasi retensi riwayat dan bukti pada clone sebelum mengaktifkan Edge deletion. |
| `20261207010000` marketplace | Banyak objek sudah tersedia, termasuk `orders`, `payments`, `order_timeline`, shipment, dispute, dan legacy payout. Jangan replay migration dasar secara buta. Replay dapat mengganti RPC dengan versi lebih lama atau menimpa policy yang berbeda. |
| `20261207020000` pembayaran manual | Diterapkan sebagian secara faktual. Tabel metode pembayaran, bukti, dan order items ada. Constraint order belum menerima `waiting_payment` dan `waiting_confirmation`, constraint payment belum menerima `proof_submitted`, `verified`, dan `rejected`. Tiga signature lama masih mengembalikan `jsonb`. Kolom refund manual belum ada. |
| `20261207030000` kontrak transaksi | Belum setara. RPC cancel/expiry/auto-complete dan grant yang diharapkan belum ditemukan. Timeline memang menyimpan `event_type`, shipment evidence menyimpan `evidence_type`. Publikasi Realtime `messages` sudah ada. |
| `20261207040000` aksi Admin | Belum berlaku. RPC `loopin_admin_action` dan kolom kategori `slug` serta `updated_at` tidak ada. ID kategori dan FK produk bertipe teks sesuai migration baru. |
| `20261207050000` penyelarasan akses | Migration baru, disiapkan lokal. Guard profil mencakup INSERT/UPDATE, direct DELETE profil dan mutasi log dibatasi, RPC checkout/status lama dinonaktifkan untuk client, hak execute pembayaran manual dipersempit, dan upload bukti memerlukan folder milik aktor serta hubungan ke pesanan. |

Agregat pada waktu audit mengembalikan nol baris status untuk `orders`, `payments`, dan `order_disputes`, serta nol payout request. Angka ini harus diperiksa ulang sebelum rollout dan tidak mengizinkan penghapusan atau reset tabel.

## 2. RPC, trigger, RLS, dan Storage

- Trigger Auth `on_auth_user_created` masih mengisi profil melalui `handle_new_user`. Trigger pembaruan produk dan perlindungan profil juga aktif. Guard profil hosted masih memakai klaim role model lama. Migration baru menggunakan role eksekusi PostgreSQL untuk membatasi field identitas dan status pada penulisan langsung oleh client, serta mempertahankan jalur Auth dan RPC Admin.
- Checkout hosted masih punya constraint status lama. RPC verifikasi bawaan sebagian tersedia dan beberapa manual-payment RPC memberikan privilege EXECUTE ke `anon`. Pemeriksaan hanya membaca grant dan definisi; tidak mencoba operasi akun tak berizin di hosted. Tes lokal gagal pada kontrak guard saat migration penyelarasan dilewati dan lulus setelah migration diterapkan.
- Hosted menunjukkan RLS aktif pada tabel publik yang diperiksa. Policy terbuka pada profil, policy Admin historis yang memeriksa role tanpa status aktif, dan izin mutasi langsung audit log perlu direkonsiliasi. Terapkan hardening profil dan penyelarasan yang baru dalam jalur staging. Audit ulang policy produk/laporan lama setelah client yang memakai RPC atomik siap. Policy izin lama harus diperiksa karena beberapa policy permisif dapat berlaku bersamaan.
- Bucket `avatars` dan `products` publik; `evidence`, `payment-proofs`, dan `seller-qris` privat. Kelima bucket membatasi berkas ke 5 MB dan MIME JPEG, PNG, WebP. Policy bukti hosted masih lebih lebar daripada kontrak upload lokal. Pertahankan URL publik gambar produk/avatar selama migrasi policy SELECT metadata dan cek byte serta signed URL melalui integrasi sebelum rollout.
- Penyelarasan tidak menjadwalkan masa kedaluwarsa checkout dan penyelesaian otomatis. Hosted tidak memiliki `pg_cron`. Jadwal perlu keputusan deployment tersendiri, dengan aktor service yang terbatas dan pemantauan jumlah pesanan yang diproses.

## 3. Rollout aman

1. Tentukan project atau branch staging dan identitas target produksi secara eksplisit. Ambil snapshot skema dan grant, ekspor definisi RPC/trigger/policy aktual, dan verifikasi ketersediaan backup/PITR. Simpan snapshot atau ekspor di penyimpanan terbatas.
2. Buat clone staging dari bentuk skema hosted. Gunakan data sintetis, termasuk dua seller, satu customer, satu admin, pesanan legacy, bukti Storage, dan akun dengan pesanan final. Cocokkan constraint serta daftar versi. Rekonsiliasi `wishlist_items` dan marketplace yang sudah ada hanya setelah kesetaraan objek dibuktikan.
3. Susun migrasi forward untuk drift hosted. Uji jalur `01010000` dan `01020000` pada clone. Hentikan jika ada FK tambahan yang menghalangi anonimisasi atau retensi bukti. Profil dan produk lama tidak boleh dihapus melalui rollout.
4. Perlakukan `07020000` dan `07030000` sebagai satu cutover transaksi. Uji perubahan signature, pemanggil aktif, status legacy, dan penggantian fungsi dalam satu transaksi cutover agar client tidak melihat keadaan antara keduanya. Jangan menjalankan file mentah berurutan melalui deployment terpisah. Pertahankan tabel dan baris historis. Pastikan pemanggil gateway/payout lama sudah dihentikan sebelum pencabutan grant atau penggantian fungsi.
5. Jalankan `07040000` dan `07050000` setelah prasyarat manual dan policy tersedia. Periksa juga kompatibilitas client lama yang masih mengirim write langsung, khususnya Admin dan profil. Staging harus membuktikan bahwa Customer, Seller, dan Admin menjalankan alur utama dengan SDK dan kredensial pengguna, serta pihak lain tetap tidak dapat membaca bukti.
6. Verifikasi staging Auth dengan akun uji dan inbox terotorisasi. Cocokkan allowlist native `com.example.loopin://auth-callback` dan URL web persis dengan konfigurasi app. Gunakan device yang meminta reset untuk membuka tautan PKCE, konfirmasi form recovery muncul, simpan kata sandi baru, lalu cek kata sandi lama ditolak. Cek tautan kedaluwarsa dan callback salah secara terpisah.
7. Sebelum rollout produksi, ulangi metadata, agregat status, dan smoke stage. Siapkan rollback dengan restorasi definisi fungsi/grant/policy yang diekspor dan penghentian rollout client. Hindari rollback dengan menghapus kolom atau mempersempit constraint lama setelah data berstatus baru sudah masuk. Bila state baru sudah terbentuk, gunakan forward fix yang mempertahankan kedua representasi hingga rekonsiliasi selesai.

Referensi untuk redirect dan lingkungan terisolasi. [Supabase Redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls) dan [Supabase Branching](https://supabase.com/docs/guides/platform/branching).

## 4. Password reset hosted

Endpoint pengaturan Auth publik merespons HTTP 200. Provider email aktif dan konfirmasi email diperlukan. Endpoint publik tidak memperlihatkan allowlist redirect, template, SMTP, atau inbox. MCP yang tersedia mengaudit database; tidak ada bukti bahwa konfigurasi Auth hosted dapat diperiksa melalui koneksi itu. Reset hosted end-to-end memerlukan target uji dan inbox terotorisasi untuk menangkap email. Tidak ada permintaan reset yang dikirim ke alamat production yang belum diotorisasi. Pengujian Auth backend di staging lokal menggunakan Mailpit dan PKCE yang sebenarnya.

## 5. Verifikasi akhir

| Pemeriksaan | Hasil |
| --- | --- |
| Flutter dependencies | `flutter pub get` lulus dengan dependency SDK `integration_test`. |
| Formatter | 130 file diperiksa, 0 berubah. |
| Analyzer | 0 error, 0 warning, 94 info. Impor Material pada SDK ini masih menghasilkan info deprekasi. |
| Unit dan widget Flutter | 95 tes lulus, termasuk regresi sesi pesanan. |
| PostgreSQL | Regresi transaksi, Admin atomik, dan penyelarasan policy lulus. Tes guard gagal sesuai harapan ketika migration penyelarasan dilewati. |
| Backend E2E | Dua skenario lulus terhadap Supabase lokal terisolasi dengan Auth, Mailpit, PostgREST, PostgreSQL, dan Storage sungguhan. |
| Build Android debug | Lulus. APK aplikasi biasa disimpan sebagai `build/app/outputs/flutter-apk/app-readiness-debug.apk`. |
| Android UI E2E | ANDROID_FINAL |

Harness Android menggunakan package `com.example.loopin.uitest`, akun sintetis, dan `adb reverse` ke stack sementara. Login setiap peran menggunakan sesi Auth nyata. Bukti foto dipilih melalui fixture picker agar tidak membaca galeri pribadi, sedangkan upload dan download berjalan melalui Storage. Profile provider membaca REST karena stack uji tidak menyalakan Realtime. Android mengenali intent `com.example.loopin://auth-callback` untuk APK uji. Resolusi intent ini belum membuktikan pengiriman email reset hosted atau dispatch dari kotak masuk.

### Bug dan hasil regresi

- Penyegaran detail pesanan terlewat saat sesi berpindah dari Seller ke Customer. Pada perangkat, order sudah `shipped` di database tetapi tombol konfirmasi penerimaan tidak muncul. Provider sebelumnya hanya bergantung pada repository. Tes unit baru mencatat satu pembacaan saat mengharapkan dua untuk akun berbeda. Provider daftar dan detail sekarang mengikuti UID pengguna dan tidak membaca order saat logout. Tes terfokus lulus setelah perbaikan.
- Harness Android awal memiliki tiga masalah fixture dan alat uji. Penunggu tombol mengakses `Finder.last` sebelum hasil tersedia, keyboard tiruan tidak terdaftar pada perangkat, dan file PNG lama gagal didekode. Penunggu sekarang menunggu finder mentah, fokus keyboard dilepas melalui Flutter, dan bukti memakai PNG valid. Skema lokal ditambah kolom profil/produk dan view yang benar-benar diminta UI. Perubahan fixture tidak diterapkan ke hosted.
- Pemeriksaan ulang di HP sebelumnya gagal sebelum test Dart dijalankan karena Android menolak pemasangan dengan `INSTALL_FAILED_USER_RESTRICTED`. Retry memakai paket uji terpisah setelah pengguna memilih HP sebagai perangkat target.

### Gerbang deployment

Migration hosted tetap ditahan sampai target staging yang disetujui lulus dry-run skema, callback email reset, dan UI dari awal sampai akhir. Pembuatan profil, policy produk/laporan legacy, retensi bukti penghapusan akun, dan jadwal expiry/auto-complete tetap memerlukan persetujuan dan verifikasi sebelum aktivasi di hosted.
