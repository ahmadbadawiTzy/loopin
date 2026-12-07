# Setup database development tanpa Docker

Status 2026-10-29: pemilik melaporkan kedua migration dan seed berhasil diterapkan pada development. Suite SQL belum lulus: percobaan pertama gagal pada proteksi DELETE SQL Storage dan telah diperbaiki di repository; menunggu pengujian ulang. Project di `config/dev.json` dikonfirmasi pemilik sebagai development. Tidak ada perintah di bawah yang boleh diarahkan ke produksi.

## 1. Preflight dahulu

Buka **Supabase Dashboard → project development → SQL Editor**. Salin seluruh isi `supabase/preflight.sql` dan jalankan. Skrip ini hanya membaca katalog, jumlah akun, dan konfigurasi bucket; tidak mengambil email, nomor WhatsApp, password, atau token.

Tinjau hasil sebelum menerapkan migration:

- `existing_auth_users` harus 0. Jika ada akun, berhenti: perlu rencana backfill profil yang disetujui, bukan menghapus akun lama.
- Belum ada tabel/enum Loopin maupun bucket `product-images`. Jika ada, berhenti: jangan menghapus atau menjalankan ulang migration untuk memaksa cocok.
- Belum ada policy pada `storage.objects`. Policy lama dapat bergabung dengan policy baru melalui OR sehingga melemahkan batasan. Perlu review jika ada.
- `pg_trgm` bila sudah terpasang harus berada di schema `extensions`. Schema lain perlu penyesuaian terarah, bukan pemindahan extension diam-diam.
- Tabel `public` lain perlu ditinjau jika ditemukan, terutama bila RLS belum aktif.

Kirim hasil preflight ke agent. Tidak perlu mengirim kredensial. Jika hasil tidak sesuai, **jangan lanjut ke langkah 2**.

## 2. Terapkan migration sesuai urutan setelah preflight ditinjau

Jalankan isi setiap file berikut secara lengkap dan terpisah pada SQL Editor sebagai role `postgres`:

1. `supabase/migrations/20261028135952_fondasi_loopin.sql`
2. `supabase/migrations/20261028140126_storage_dan_rpc_admin.sql`
3. `supabase/seed.sql`

Dua migration memiliki transaksi `begin`/`commit`. Bila suatu migration gagal, jangan lanjut, jangan mengulang secara membabi buta, dan jangan menghapus tabel. Catat nama file, SQLSTATE/pesan error tanpa data sensitif; jalankan `rollback;` bila sesi masih dalam transaksi gagal, lalu minta review. Migration pertama tidak dibuat idempoten agar benturan tidak tersembunyi. Seed hanya kategori dan memakai `ON CONFLICT (slug) DO NOTHING`.

Skrip tidak mengubah pengaturan email confirmation, SMTP, redirect Auth, atau password; tidak membuat akun admin. Trigger pada `auth.users` memang bagian desain pembuatan profil FR-AUTH-001 dan selalu memberi role user.

Jika diterapkan manual, simpan bukti file+checksum+waktu+hasil di laporan fase. Jangan menjalankan `supabase db push` di masa depan sebelum merekonsiliasi migration history remote dengan file yang sudah diterapkan manual. Jangan memakai `db reset` terhadap remote.

## 3. Jalankan suite SQL

Salin **seluruh** `supabase/tests/001_rls.test.sql` ke SQL Editor development lalu jalankan sebagai `postgres`.

Jika sebelumnya mendapat error `storage.protect_delete()`, jalankan `rollback;` tersendiri terlebih dahulu, lalu ganti isi query dengan **seluruh versi file terbaru**. Jangan menjalankan ulang migration/seed untuk perbaikan tes ini. Migration sudah mengaktifkan RLS; tes tidak memerlukan penonaktifan RLS, perubahan policy, bypass guard Storage, atau penonaktifan trigger.

- Suite membuat extension pgTAP bila belum ada, fixture lima pengguna Auth **tanpa email/password**, kategori/produk/foto metadata/laporan/log, serta mensimulasikan JWT dengan `SET LOCAL ROLE`.
- Promosi admin hanya fixture dalam transaksi tes; tidak ada kredensial admin permanen.
- Suite mengumpulkan keluaran TAP. Baris `not ok` diubah menjadi exception agar layar “Success” tidak menyembunyikan kegagalan assertion. Hasil terakhir menampilkan TAP; harus semua `ok` dan plan jumlah tes sesuai.
- Transaksi selalu diakhiri `rollback`, sehingga fixture dan pemasangan extension baru tidak disimpan. Bila error terjadi sebelum akhir, jalankan `rollback;` dan kirim error; jangan menonaktifkan RLS/constraint untuk meluluskan tes.
- Benturan UUID atau slug fixture sengaja menyebabkan gagal, bukan menimpa data yang ada.

Pengujian ini memverifikasi trigger pembuat profil dengan insert ke Auth sebagai owner. Alur signup HTTP, verifikasi email, serta penyimpanan sesi Flutter tetap memerlukan tes Fase 2; jangan mengklaim itu sudah lulus.

Jika memakai koneksi SQL tepercaya lokal milik pemilik, CLI tersedia di `D:/devtools/supabase-2.122.0/bin/supabase.exe`. `test db --linked` saat ini gagal karena belum ada link/auth CLI. Jangan memasukkan password database/access token ke chat, argumen command yang tercatat, source, atau config Flutter. Tidak perlu menghubungkan CLI untuk jalur SQL Editor ini.

## 4. Storage harus diuji lewat HTTP juga

pgTAP memeriksa insert metadata folder orang lain, helper izin path (folder sendiri diizinkan, folder lain ditolak), dan konfigurasi bucket. Suite tidak lagi menjalankan DELETE SQL Storage: managed guard menolak operasi tersebut terlepas dari ownership, sehingga bukan cara menguji RLS penghapusan. **SQL ini tidak membuktikan penolakan hapus file lintas pemilik atau upload MIME/ukuran fisik yang salah.** Ketiganya tetap wajib melalui runner HTTP.

Untuk tes HTTP, pemilik menyiapkan dua akun **khusus tes development**, role user aktif dengan nomor WhatsApp valid. Ambil access token sesi masing-masing secara lokal. Jangan memakai akun pribadi atau token admin.

1. Salin `config/storage-test.example.json` ke `config/storage-test.local.json`.
2. Isi access token A/B sendiri, tanpa mengirim token ke chat. `confirmDevelopment` harus `true`. File lokal sudah dilindungi `config/*.json` di `.gitignore`; jangan jadikan file ini input build Flutter.
3. Jalankan `node tools/test_storage.mjs config/storage-test.local.json` (Node ≥20).
4. Simpan keluaran PASS/FAIL tanpa token. Exit code harus 0 dan cleanup lulus.

Runner memverifikasi identitas/role lewat Auth dan profil, membuat dua produk fixture pending, mengunggah PNG kecil, mencoba folder orang lain, overwrite, MIME text/plain dan file >5 MB, serta mencoba metadata foto keenam. Cleanup menghapus path yang dibuat run tersebut melalui Storage API dahulu, baru menghapus produk. Tidak membuat akun atau mengganti data profil.

Runner menyimpan ID/path fixture ke `config/storage-test-run.local.json` agar kegagalan/interupsi bisa ditinjau. Jika berkas ini tertinggal, review dan bersihkan hanya fixture tersebut memakai akun pemilik yang sesuai; jangan menghapus data lain. Cleanup yang gagal bukan tes lulus.

## Kontrak backend untuk fase Flutter berikutnya

- Kontak: `get_seller_contact(p_product_id)` hanya untuk user login aktif, produk publik dan bukan produk sendiri. `get_public_seller` hanya nama+kota untuk produk publik.
- Foto: panggil `prepare_product_image_edit` sebelum perubahan foto produk lama, lalu unggah file **UUID baru**. UPDATE/upsert file lama ditolak untuk mencegah race terhadap approve. Perubahan urutan/metadata foto juga mengembalikan moderasi ke pending.
- Produk baru: available+pending; kolom moderasi, ownership dan waktu terproteksi. Mengubah status saja mempertahankan moderasi. Mengubah konten mengembalikan pending.
- Hapus produk: bila perlu prepare edit, hapus semua file folder produk via Storage API, baru hapus produk. Database menolak penghapusan produk saat file masih ada; jangan menghapus metadata `storage.objects` lewat SQL sebagai pengganti byte file.
- Admin menulis hanya melalui `admin_moderate_product`, `admin_set_user_status`, `admin_save_category`, `admin_delete_category`, `admin_handle_report`; statistik/daftar pengguna melalui `get_admin_dashboard` dan `admin_list_users`. RPC memeriksa admin aktif di awal, mengunci baris untuk transisi, dan menulis audit dalam transaksi yang sama untuk aksi tulis.
- Hapus akun SECURITY DEFINER, cleanup file akun, legal, serta hardening rilis tetap Fase 6; belum diimplementasikan di dua migration ini.

## Pemeriksaan lokal yang sudah bisa dijalankan

`node tools/check_secrets.mjs` memindai pola kandidat tanpa mencetak nilai secret. `node --check tools/test_storage.mjs` memeriksa sintaks JavaScript saja. `node tools/check_sql.mjs <path-package-libpg-query>` memakai parser PG17 sementara di luar repository: sintaks SQL, **bukan** eksekusi/kompilasi body PL/pgSQL atau hasil RLS.

`node --test tools/tests/storage_sql_contract.test.mjs` memeriksa regresi statis agar suite SQL tidak kembali memakai DELETE/TRUNCATE langsung pada managed Storage atau bypass proteksinya. Ini bukan pengganti tes HTTP ownership.

Referensi: [RLS Storage](https://supabase.com/docs/guides/storage/security/access-control), [pgTAP Supabase](https://supabase.com/docs/guides/database/extensions/pgtap), [CLI Supabase](https://supabase.com/docs/guides/local-development/cli/getting-started), [parser PostgreSQL untuk Node](https://github.com/constructive-io/libpg-query-node).
