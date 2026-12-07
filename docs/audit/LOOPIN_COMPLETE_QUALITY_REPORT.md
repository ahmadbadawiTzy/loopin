# Laporan kualitas aplikasi Loopin

Tanggal pemeriksaan 7 Desember 2026, WIB.

## Status

Audit menemukan pemblokir alur transaksi yang luput dari suite Flutter. Perbaikan diuji dengan PostgreSQL terisolasi dan regresi Flutter lokal. Definition of Done seluruh aplikasi belum terpenuhi karena pengujian aplikasi lengkap terhadap Supabase, Auth, Storage, dan perangkat belum tersedia dari salinan proyek ini. Perubahan SQL dan Edge Function belum diterapkan ke lingkungan hosted.

## Temuan, akar penyebab, dan perbaikan

| Area | Akar penyebab dan dampak | Perbaikan |
| --- | --- | --- |
| Migration transaksi | Migration pembayaran manual mencoba mengganti tipe hasil tiga RPC PostgreSQL dari `jsonb` ke `void` melalui `CREATE OR REPLACE`. Instalasi dari urutan migration yang tersedia berhenti pada konfirmasi penerimaan. | Hapus dan buat ulang ketiga signature terdampak dalam transaksi atomik dan pulihkan grant pengguna terautentikasi. |
| Riwayat transaksi | Sembilan operasi menulis ke `order_timeline.status`. Skema dan pembaca Flutter memakai `event_type`. Seluruh operasi terkait dapat rollback. | Migration perbaikan mendefinisikan ulang RPC dengan kolom yang benar dan mempertahankan signature yang dipakai aplikasi. |
| Pengiriman | RPC menulis `order_id` dan `stage` ke `shipment_evidence`. Tabel mengharuskan `shipment_id` dan nilai `evidence_type` tertentu. | Pakai kolom dan tipe bukti yang sesuai. Validasi resi minimum lima karakter serta tiga objek bukti berbeda pada folder penjual dan pesanan. |
| Checkout dan stok | Pencocokan idempotensi memakai pola prefix, waktu kedaluwarsa dihitung ulang, dan permintaan yang sama berlomba sebelum mengunci stok. Produk yang hilang dapat menghasilkan checkout parsial. Pemeriksaan akun aktif, telepon, dan pesanan aktif juga terlewat. | Serialisasi retry per pembeli dan kunci, cocokkan kunci persis untuk format lama dan baru, kembalikan referensi serta waktu yang konsisten, dan rollback jika daftar produk tidak lengkap. Pulihkan validasi akun, telepon, dan pesanan aktif. Kunci produk secara deterministik. |
| Bukti dan tujuan transfer | RPC hanya memeriksa string path, termasuk ketika objek pembayaran belum ada. Tampilan memilih tujuan transfer dari metode aktif walau sudah ada snapshot pesanan, dan respons lama berpotensi masih tampil saat metode berubah. | Periksa objek pembayaran dalam folder pembeli dan pesanan. Pertahankan snapshot ketika metode yang sama dipakai kembali. Muat instruksi metode dari hasil tersimpan setelah pemilihan dan cegah pergantian subpesanan atau pengunggahan bersamaan. |
| Notifikasi dan otorisasi transaksi | Notifikasi tidak mengisi `reference_type`, sehingga ketukan gagal membuka pesanan. Pembanding kepemilikan SQL dengan `NULL` dapat melewati kondisi penolakan. Grant pemeliharaan tidak mencabut hak eksekusi bawaan. | Gunakan referensi pesanan bertipe teks, cek kepemilikan dengan `IS DISTINCT FROM`, dan batasi RPC kedaluwarsa serta penyelesaian otomatis kepada service role. |
| Katalog dan kategori | Respons kosong atau gagal menghasilkan ID kategori dari slug. ID tersebut tidak cocok dengan FK UUID dan dapat menampilkan kategori nonaktif. Query katalog anonim juga menyertakan tabel `profiles` yang akses anonimnya dicabut. | Pertahankan daftar kosong, teruskan kegagalan ke UI, lengkapi nama penjual melalui `public_profiles`, dan gunakan pilihan kosong saat kategori produk lama tidak tersedia untuk dipilih. |
| Registrasi dan navigasi | Signup dengan konfirmasi email menghasilkan pengguna tanpa sesi. Upsert profil saat itu gagal akibat RLS dan tampilan memberi hasil yang keliru. Redirect halaman Customer juga mengirim Admin nonaktif kembali ke dashboard yang menolaknya. | Tunda akses profil hingga tersedia sesi, tampilkan konfirmasi email, dan cek status aktif di cabang redirect Admin. Pindahkan pemeriksaan `mounted` sebelum membaca provider setelah operasi auth. |
| Chat | Profil lawan bicara dibaca lewat tabel dengan RLS owner/admin. Publikasi pesan Realtime bergantung pada konfigurasi luar migration. Aksi tanda baca memberi izin UPDATE tingkat tabel. Pengiriman gagal dapat menyentuh controller yang sudah dilepas. | Ambil nama via `public_profiles`, daftarkan tabel pesan pada publikasi Realtime bila tersedia, batasi grant UPDATE ke `is_read`, dan lindungi lifecycle serta draft pesan baru. |
| Profil dan alamat | Controller avatar menyimpan error ke state tanpa meneruskannya ke tampilan yang menunggu hasil. Draft checkout disimpan bersama untuk seluruh akun perangkat. | Teruskan error avatar dan lindungi callback picker/dialog dengan `mounted`. Simpan alamat checkout per akun setelah checkout berhasil. Draft global lama dibiarkan di penyimpanan lokal dan tidak dimuat. |
| Edge penghapusan akun | Status final yang dianggap aman berbeda dari RPC cleanup. Kegagalan lookup dapat tersembunyi sebelum penghapusan media. Tipe helper memakai parameter generik client yang tak sesuai dengan tipe yang dipakai. | Samakan preflight ke status `completed` dan `cancelled`, tangani kegagalan akses sebelum penghapusan, sempitkan tipe helper ke Storage, dan pin versi SDK Edge. |
| Android | AGP 9.1.0 ditolak oleh Flutter yang terpasang. | Naikkan AGP ke 9.1.1, minimum yang diterima oleh SDK setempat. Validasi dependency build tetap aktif. |

Status transaksi utama tetap `waiting_payment`, `waiting_confirmation`, `processing`, `shipped`, `completed`, `cancelled`, dan `disputed`. Pembayaran dan refund berjalan manual.

## Verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter pub get` | Berhasil. Pub melaporkan 37 versi lebih baru di luar constraint saat ini. |
| `dart format --set-exit-if-changed lib test` | Lulus. 124 file diperiksa, 0 berubah. |
| `dart analyze` | Exit 0. 0 error, 0 warning, 90 info. Baseline juga 90 info, termasuk deprekasi impor Material pada SDK yang terpasang. |
| `flutter test --no-pub --reporter expanded` | Lulus. 93 tes unit, widget, dan repository. Baseline sebelum perbaikan 90 tes. |
| Suite repository | Kontrak REST wishlist dan regresi kategori serta signup lulus dalam suite Flutter. Dua tes baru menggunakan server HTTP loopback dengan respons terkontrol. |
| `supabase/tests/run_manual_transaction.sh` | Lulus. PostgreSQL 16 menjalankan migration transaksi nyata pada fixture fondasi minimal, tanpa jaringan. Skenario mencakup checkout multi-penjual dan replay, penolakan pembelian ganda, bukti yang hilang, larangan verifikasi lintas penjual, penolakan dan unggah ulang, snapshot rekening yang stabil, resi dan bukti pengiriman, penerimaan, stok pembatalan, serta sengketa Admin. Fixture di-rollback dan container dihentikan. |
| `npx --yes deno check supabase/functions/delete-account/index.ts` | Lulus. |
| `flutter test integration_test --no-pub -d eb9c29d27d73` | Terhalang. Flutter melaporkan dependency SDK `integration_test` absen. Direktori suite dan fixture perangkat juga absen. |
| E2E Flutter ke Supabase | Belum dijalankan. PostgreSQL fixture menguji alur RPC dan metadata Storage. Pengujian tersebut tidak mencakup UI perangkat, Supabase Auth HTTP, byte objek Storage, Realtime WebSocket, atau deployment Edge. |
| `flutter build apk --debug --no-pub` | Lulus. APK tersedia di `build/app/outputs/flutter-apk/app-debug.apk`. Gradle masih melaporkan peringatan kompatibilitas mendatang. |

Reproduksi sebelum perbaikan mencakup kegagalan migration karena perubahan tipe hasil RPC, kegagalan checkout pada `order_timeline.status`, kategori palsu pada respons kosong, dan penolakan AGP oleh Flutter. Suite SQL dan tes kategori lulus setelah perbaikan.

## File yang diubah

- Android dan router. `android/settings.gradle.kts`, `lib/core/router/app_router.dart`.
- Auth dan profil. `lib/features/auth/data/auth_repository.dart`, `lib/features/auth/providers/auth_provider.dart`, `lib/features/auth/presentation/login_page.dart`, `lib/features/profile/presentation/profile_page.dart`.
- Katalog dan produk. `lib/features/catalog/data/catalog_repository.dart`, `lib/features/product/presentation/edit_product_page.dart`.
- Chat. `lib/features/chat/data/chat_repository.dart`, `lib/features/chat/presentation/chat_pages.dart`.
- Transaksi. `lib/features/order/presentation/checkout_page.dart`, `lib/features/order/presentation/payment_page.dart`, `lib/features/order/presentation/seller_shipment_page.dart`.
- Backend. `supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql`, `supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql`, `supabase/functions/delete-account/index.ts`.
- Pengujian. `test/unit/auth_registration_repository_test.dart`, `test/unit/catalog_repository_test.dart`, `test/widget/customer_cleanup_test.dart`, `supabase/tests/fixtures/marketplace_baseline.sql`, `supabase/tests/manual_transaction.test.sql`, `supabase/tests/run_manual_transaction.sh`.

## Masalah terbuka dan risiko

- Salinan proyek tidak memuat Git metadata, migration fondasi historis, seed, `supabase/config.toml`, `001_rls.test.sql`, atau runner Storage yang disebut di `docs/DATABASE_SETUP.md`. Akibatnya kontrak tabel lama, trigger Auth, RLS penuh, upload/download HTTP, dan deployment bersih belum diverifikasi. Fixture SQL baru sengaja hanya memodelkan bagian skema lama yang diperlukan regresi transaksi.
- Dua berkas migration transaksi punya kebutuhan rollout berbeda. Migration lama diperbaiki agar jalur instalasi baru tidak berhenti. Lingkungan yang sudah mencatat migration lama tetap memerlukan migration perbaikan yang baru. Periksa riwayat migration terhadap backend terisolasi sebelum deploy.
- Pengiriman email reset password sudah ada. Callback recovery yang menyelesaikan penggantian password di UI belum ada, dan konfigurasi redirect/email backend belum diverifikasi.
- Beberapa aksi Admin masih menulis perubahan dan log audit dalam dua request. Kegagalan request log dapat muncul setelah data berubah, dan UPDATE tanpa baris terdampak masih bisa terlihat berhasil. Kontrak RPC Admin historis perlu diverifikasi dari fondasi asli.
- Validasi pembelian ulang sekarang menolak produk dalam pesanan aktif. Toggle produk milik penjual masih dapat menampilkan status listing yang berbeda dari ketersediaan stok. Regresi konkurensi checkout antar-sesi juga belum diukur dengan dua koneksi simultan.
- Penyimpanan alamat yang tersedia berupa satu draft per akun di perangkat. Buku alamat dengan beberapa entri belum ditemukan. Kontrol pada tiap halaman Customer, Seller, dan Admin belum diuji satu per satu pada perangkat nyata.
- Pemanggil terjadwal untuk RPC kedaluwarsa dan penyelesaian otomatis tidak ditemukan di workspace. Konfirmasi jadwal aktif pada backend dev diperlukan agar reservasi yang ditinggalkan dilepas otomatis.
- Edge deletion masih punya risiko kegagalan parsial antara penghapusan media, cleanup database, dan penghapusan Auth. Paging dan penghapusan media nested saat akun dihapus, retensi bukti transaksi dan data penerima, serta status legacy memerlukan rekonsiliasi dan regresi khusus. Bukti upload yang berhasil saat RPC berikutnya gagal juga dapat tersisa.
- Penanganan foto native masih memakai `dart:io`. Build dan alur browser, iOS, Realtime, OAuth Google, otorisasi hosted, serta kinerja perangkat tidak tercakup oleh verifikasi Android debug dan suite lokal.

## Tindak lanjut setelah login ulang MCP

### Implementasi

- **Pemulihan kata sandi.** Tambahkan callback native `com.example.loopin://auth-callback` dan redirect web tanpa query atau fragmen. Aplikasi membuka form kata sandi baru setelah event recovery Supabase cocok dengan pengguna dalam sesi. Form memvalidasi konfirmasi, menyimpan kata sandi, lalu dapat menutup sesi recovery untuk login ulang. Sebelum rollout, masukkan callback native dan URL web yang dideploy ke daftar Redirect URLs Supabase. Tes Auth lokal sudah menguji pertukaran kode PKCE dari email, penolakan kata sandi lama, dan login dengan kata sandi baru.
- **Aksi Admin atomik.** Moderasi produk, status pengguna, simpan/toggle/hapus kategori, dan penyelesaian laporan memakai `loopin_admin_action`. Fungsi memeriksa Admin aktif, memperoleh identitas pelaku dari sesi, menolak target atau transisi yang tidak sah, dan menyimpan mutasi beserta log audit dalam satu transaksi. Tes PostgreSQL membuktikan mutasi ikut rollback ketika penulisan log gagal.
- **Verifikasi skema hosted secara baca-saja.** MCP terhubung ke referensi yang sama dengan konfigurasi aplikasi. Metadata mengonfirmasi `categories.id` dan `products.category_id` bertipe teks serta kolom `slug` dan `updated_at` kategori belum tersedia. Migration baru mempertahankan ID teks dan menambahkan kedua kolom secara aditif. Riwayat hosted hanya mencatat migration `wishlist_items`, walau sebagian objek transaksi sudah ada. View `public_profiles`, tabel permintaan penghapusan akun, dan ekstensi `pg_cron` belum tersedia.
- **Integrasi backend nyata.** Runner baru menyalakan Supabase lokal terisolasi dengan Auth, PostgREST, PostgreSQL, Storage, dan Mailpit. Skenario marketplace membuat akun Customer, Seller, dan Admin, memoderasi produk, checkout, mengunggah dan mengunduh bukti privat, memverifikasi bukti, mengirim, serta mengonfirmasi penerimaan. Akses pihak lain ke pesanan dan bukti juga diperiksa. Skema historis yang belum tersedia tetap direpresentasikan oleh fixture lokal. API dan penyimpanan file benar-benar dijalankan oleh Supabase lokal.

### Hasil tindak lanjut

| Pemeriksaan | Hasil |
| --- | --- |
| Tes widget pemulihan kata sandi | Lulus. Callback recovery membuka form dan konfirmasi yang berbeda ditolak. |
| `flutter test --no-pub --concurrency=3 --reporter expanded` | Lulus. 94 tes. |
| `dart format --set-exit-if-changed lib test integration` | Lulus. 128 file, 0 perubahan. |
| `dart analyze` | 0 error, 0 warning, 93 info. Dua info tambahan berasal dari impor Material dan satu dari lint gaya tes integrasi. |
| `supabase/tests/run_manual_transaction.sh` | Lulus. Regresi transaksi dan aksi Admin termasuk rollback log. |
| `supabase/tests/run_backend_integration.sh` | Lulus. Dua skenario end-to-end API di Supabase lokal dengan Auth, PostgREST, dan Storage sungguhan. |
| `flutter build apk --debug --no-pub` | Lulus. APK debug berhasil dibuat dengan validasi build aktif. |

File tambahan utama mencakup `lib/features/auth/presentation/reset_password_page.dart`, konfigurasi deep link Android/iOS, `lib/features/admin/data/admin_repository.dart`, `supabase/migrations/20261207040000_atomic_admin_actions.sql`, `supabase/tests/admin_actions.test.sql`, `supabase/tests/run_backend_integration.sh`, dan dua suite dalam `integration/`. Perubahan Auth juga terdapat pada repository, provider, router, dan unit/widget test yang mengimplementasikan kontrak repository.

E2E di level backend telah diuji secara terisolasi. E2E UI perangkat terhadap backend yang sama, pengaturan redirect hosted, callback iOS, Google OAuth, dan fungsi penghapusan akun hosted masih perlu verifikasi. Project MCP menunjuk ke endpoint konfigurasi aplikasi, sehingga pemeriksaan hosted terbatas pada metadata. Rollout menunggu rekonsiliasi migration historis dan target staging yang terkonfirmasi.
