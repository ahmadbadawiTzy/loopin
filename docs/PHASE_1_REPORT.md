# Laporan persiapan Fase 1 — 2026-10-28

Task: menyiapkan fondasi Database + RLS + Storage + RPC dan tes tanpa Docker (requirement: NFR-SEC-001..006, FR-AUTH-001, FR-PROFILE-001, FR-PRODUCT-002..006, FR-IMAGE-001, FR-WA-001, FR-REPORT-001, FR-ADM-002..008; PRD F-G).

**Status 2026-10-29: pemilik melaporkan kedua migration dan seed berhasil diterapkan di development. Suite SQL pertama gagal pada proteksi DELETE Storage; tes sudah diperbaiki lokal, hasil ulang backend belum diverifikasi. Fase 2 tidak dimulai.** Setup Fase 0 sudah dilaporkan lulus sebelum perubahan Fase 1. Docker tidak dipasang/dipakai sesuai instruksi terbaru pemilik. Tidak membuat UI fitur baru.

## File diubah

| File | Tujuan |
|---|---|
| supabase/migrations/20261028135952_fondasi_loopin.sql | Enam tabel+sembilan enum sesuai PRD, constraint/index, RLS sejak transaksi pembuatan tabel, grant kolom, helper role/ownership, trigger profil/produk/foto/laporan, RPC kontak dan info penjual publik |
| supabase/migrations/20261028140126_storage_dan_rpc_admin.sql | Bucket 5 MB/MIME, policy Storage, prepare edit foto, guard cleanup produk, RPC admin dengan validasi/transaksi audit |
| supabase/seed.sql | Enam kategori keputusan DD-22, tanpa akun/admin/password |
| supabase/preflight.sql | Pemeriksaan katalog, extension, jumlah akun, bucket/policy sebelum instalasi development |
| supabase/tests/001_rls.test.sql | Suite pgTAP mencakup RLS-01..22 pada SQL, fixture tanpa kredensial dan rollback; kegagalan assertion diubah menjadi exception |
| tools/test_storage.mjs | Runner HTTP untuk folder/overwrite/MIME/ukuran/jumlah foto dan cleanup fixture yang dibuat run itu saja |
| config/storage-test.example.json | Template dua session user tes; nilai nyata hanya file lokal ignored |
| tools/check_sql.mjs | Pemeriksaan sintaks SQL menggunakan parser sementara di luar repo |
| docs/DATABASE_SETUP.md | Urutan setup SQL Editor development, kontrak backend, instruksi tes dan batasan |
| docs/PRD.md, README.md | Status aktual dan penjelasan penggantian foto immutable |

## Migration/policy

Kedua migration dibuat lewat CLI `migration new`; pemilik kemudian melaporkan keduanya dan seed telah berhasil diterapkan melalui SQL Editor development. Penerapan remote tidak diverifikasi langsung oleh agent. File migration kini dianggap sudah diterapkan dan tidak diedit untuk perbaikan tes. Tidak ada migration destruktif/remote SQL/auth settings yang dijalankan. Perubahan berikutnya setelah migration diterapkan harus memakai migration baru, bukan mengedit file lama.

Poin review:

- RLS diaktifkan di migration yang sama dengan setiap tabel; default grants client dicabut dan diberi eksplisit. Admin juga tidak mendapat grant langsung menulis kategori/laporan/log.
- Role hanya berasal dari profil database. Metadata signup dibaca hanya untuk nama; role selalu user. Update role/status/moderasi/ownership/waktu dibatasi grant dan trigger. Guard invoker membedakan role SQL tepercaya; tidak memakai flag GUC yang bisa dipalsukan.
- Seluruh SECURITY DEFINER memakai search_path kosong, objek berskema lengkap, dan revoke PUBLIC/anon sebelum grant minimum. Helper yang dibutuhkan guest diberi grant anon eksplisit dan hanya mengembalikan boolean/info publik minimum.
- Tindakan admin memeriksa is_admin() di awal dan mengunci baris untuk transisi. Audit SQL ditulis dalam transaksi yang sama. Tidak ada promosi admin/RPC role di aplikasi.
- Perubahan konten/foto mengembalikan pending; status availability tetap terpisah. Harga/judul/deskripsi/nama dibatasi sesuai PRD. Snapshot target laporan dibuat oleh backend, bukan dipercaya dari client.
- Migration berhenti jika ada akun Auth lama atau policy Storage existing yang perlu review; tidak backfill/delete/menimpa diam-diam. Preflight belum dijalankan pada remote sehingga asumsi project kosong belum terbukti.
- Foto memakai UUID baru, UPDATE/upsert ditolak. Ini memperketat matriks awal UPDATE pemilik dan sudah dijelaskan di PRD G.5/DATABASE_SETUP. Alasan: byte Storage bukan bagian transaksi row lock PostgreSQL, sehingga overwrite dapat berlomba dengan approve. Produk lama perlu prepare edit dahulu; file baru diunggah ketika pending.
- Delete produk ditolak jika objek Storage masih tercatat. File harus dibersihkan via Storage API dahulu, bukan SQL DELETE storage.objects. Cleanup akun SECURITY DEFINER tetap Fase 6; tidak ada klaim penghapusan akun selesai.

## Hasil pemeriksaan

| Pemeriksaan | Hasil aktual |
|---|---|
| dart format --output=none --set-exit-if-changed . | Lulus pada penutupan Fase 0 sesi ini: 14 file, 0 berubah. Tidak ada file Dart diubah pada Fase 1. |
| flutter analyze | Lulus pada penutupan Fase 0 sesi ini: No issues found, 52,1 detik. Tidak diulang untuk perubahan SQL/dokumentasi/tool Node saja. |
| flutter test | Lulus empat tes pada penutupan Fase 0 sesi ini; bukan bukti fitur backend lulus. |
| flutter build apk --debug --dart-define-from-file=config/dev.json | Lulus pada penutupan Fase 0 sesi ini (82 detik). Tidak diulang setelah SQL/tool; manifest/dependency/native/Dart tidak diubah. Peringatan KGP flutter_image_compress_common tetap ada. |
| Syntax SQL PG17 | Lulus memakai libpg-query 17.7.4 dari registry npm, integrity SHA512 arsip diverifikasi; parser dan dependency tipe hanya di temp luar repo. 104 statement migration pertama, 40 migration kedua, 7 preflight, 1 seed, 139 suite tes. **Bukan kompilasi body PL/pgSQL atau eksekusi database.** Satu kesalahan delimiter dollar pada penyusunan wrapper tes ditemukan parser, diperbaiki, dan pemeriksaan ulang lulus. |
| Sintaks JavaScript | node --check tools/test_storage.mjs, tools/check_sql.mjs, tools/check_secrets.mjs lulus. Ini tidak menjalankan tes HTTP Storage. |
| supabase test db --linked | Tidak dapat berjalan: ProjectRefNotLinkedError. CLI belum dihubungkan ke project dengan akses tepercaya. Tidak menggunakan Docker sebagai pengganti. |
| Eksekusi migration / lint database nyata | **Belum diverifikasi**; publishable key tidak punya hak DDL. Tidak ada token management/koneksi SQL tepercaya yang disediakan. Pemilik diminta menjalankan preflight pada SQL Editor. |
| HTTP Storage runner | **Belum diverifikasi**; schema belum diterapkan dan dua session akun user tes belum tersedia. Tidak membuat akun remote otomatis. |
| Secret scan | node tools/check_secrets.mjs: pemeriksaan akhir lulus, 61 file teks tanpa kandidat. Nilai token/key tidak dicetak. Scanner pola, bukan klaim audit semua byte. |
| Riwayat Git | **Belum diverifikasi**: bukan repository Git; tidak ada commit/push. |

### Status RLS per ID

Semua baris di bawah berstatus **belum diverifikasi pada Supabase**. Kolom cakupan menjelaskan berkas tes, bukan hasil lulus.

| ID | Cakupan tes yang disiapkan |
|---|---|
| RLS-01 | Guest hanya available+approved+penjual active, menolak pending/rejected/sold/hidden/suspended seller |
| RLS-02 | INSERT/UPDATE/DELETE guest pada keenam tabel |
| RLS-03 | UPDATE role diri sendiri ditolak |
| RLS-04 | account_status dilindungi, profil orang lain tidak berubah |
| RLS-05 | Insert Auth metadata role admin menghasilkan profil user; signup HTTP tetap Fase 2 |
| RLS-06 | UPDATE/DELETE produk user lain 0 baris |
| RLS-07 | Insert approved/seller orang lain ditolak |
| RLS-08 | Pemilik tidak dapat menulis moderation_status |
| RLS-09 | Edit konten approved kembali pending |
| RLS-10 | Sold/hidden tidak mengubah moderasi, sold_at diisi |
| RLS-11 | Ketujuh RPC admin ditolak non-admin; audit moderasi tidak bertambah akibat aksi gagal |
| RLS-12 | Transisi moderasi tidak valid dan approve tanpa foto ditolak |
| RLS-13 | Suspend diri sendiri/admin lain ditolak |
| RLS-14 | Laporan pelapor lain dan audit log tidak terbaca user |
| RLS-15 | UPDATE/DELETE log ditolak user dan admin client |
| RLS-16 | Suspended ditolak menulis produk/laporan/profil dan kontak; admin suspended gagal aman |
| RLS-17 | Guest kontak ditolak |
| RLS-18 | Kontak pending/rejected/sold/hidden ditolak untuk nonpemilik |
| RLS-19 | SQL insert metadata lintas pemilik/helper izin path/batas/MIME bucket. DELETE SQL tidak dipakai karena protect_delete. **HTTP hapus file lintas pemilik, MIME, ukuran, dan file nyata tetap wajib** melalui runner terpisah |
| RLS-20 | Foto keenam/path luar seller ditolak; runner HTTP menambahkan tes lima metadata valid dan foto keenam |
| RLS-21 | Kategori dipakai ditolak FK RESTRICT |
| RLS-22 | Direct kategori write ditolak non-admin dan admin wajib RPC |

Tambahan suite: batas input, audit moderasi, transisi laporan, CRUD kategori lewat RPC, larangan admin memakai kontak marketplace. Uji concurrency/stress dan alur Flutter belum dilakukan.

## Asumsi dan masalah tersisa

- Pemilik sudah mengonfirmasi project development dan meminta tidak memakai Docker. Jalur eksekusi dipilih SQL Editor, bukan mengganti backend.
- Draf migration menargetkan Supabase dengan role anon/authenticated dan schema auth/storage standar. Kondisi aktual harus dipastikan preflight.
- Penolakan overwrite adalah penguatan proteksi dari rancangan awal, bukan fitur baru atau pelonggaran RLS; belum diterapkan remote.
- Tidak ada bukti backend lulus sebelum migration/pgTAP/HTTP dijalankan. Pemeriksaan sintaks tidak dapat menemukan semua error resolusi tipe, privilege, maupun perilaku managed service Supabase.
- Reset password/auth settings, akun admin pertama, UI, hapus akun, legal, signing dan perangkat fisik tetap pekerjaan fase terkait.

## Butuh tindakan pemilik

Migration dan seed dilaporkan berhasil oleh pemilik. Jalankan ulang suite SQL terbaru setelah rollback sesuai `docs/DATABASE_SETUP.md`; jangan mengulang migration untuk perbaikan tes ini. Publikasi/produksi tidak termasuk tindakan ini. Fase 2 menunggu hasil pemeriksaan Fase 1 sesuai instruksi pemilik.

## Perbaikan tes Storage — 2026-10-29 (format L.3)

Task: memperbaiki kegagalan suite karena DELETE SQL managed Storage (requirement: RLS-19, NFR-SEC-005, NFR-TEST-001).
File diubah:
- supabase/tests/001_rls.test.sql: mengganti CTE DELETE storage.objects dengan positive/negative control helper izin path. Penghapusan fisik dan ownership DELETE tetap diuji oleh runner HTTP yang sudah tersedia, bukan dianggap lulus lewat helper.
- tools/tests/storage_sql_contract.test.mjs: dua regresi statis melarang DELETE/TRUNCATE managed Storage dan bypass proteksi/trigger/RLS pada suite SQL.
- docs/DATABASE_SETUP.md: cara rollback dan menjalankan ulang versi file terbaru; membedakan helper SQL dari tes penghapusan HTTP.
- docs/PHASE_1_REPORT.md, docs/PRD.md, README.md: mencatat penerapan migration/seed menurut laporan pemilik dan tes backend yang masih belum lulus.
Migration/policy: tidak ada yang diubah atau dibuat. RLS dan storage.protect_delete tetap aktif. Hash lokal migration sebelum/sesudah perubahan tes harus identik; bukan bukti checksum remote.
Akar masalah: DELETE langsung berada pada top-level CTE yang mengharapkan 0 baris. Guard Storage melempar 42501 sebelum hasil tersebut tersedia; exception tidak tertangkap assertion. Error ini tidak membuktikan ownership policy aplikasi salah dan bukan alasan melonggarkan policy.
Verifikasi:
- node --test tools/tests/storage_sql_contract.test.mjs: sebelum fix 1 gagal/1 lulus (menangkap DELETE lama), setelah fix 2 lulus/0 gagal. Pemeriksaan ini statis, bukan eksekusi RLS database.
- node tools/check_sql.mjs <parser-temp>/package: lulus; suite kini 140 statement SQL (sebelumnya 139). Parser libpg-query 17.7.4 + tipe 17.6.2 dipulihkan di temp luar repo, integrity SHA512 arsip diverifikasi. Percobaan awal memakai path parser yang sudah terhapus gagal MODULE_NOT_FOUND, lalu instalasi temp dipulihkan dan parse ulang lulus. Bukan kompilasi body PL/pgSQL/tes backend.
- node --check tools/test_storage.mjs: lulus; runner tidak diubah, sudah menggunakan Storage API DELETE lalu memeriksa file A masih ada setelah percobaan oleh B.
- node tools/check_secrets.mjs: lulus, 62 file teks tanpa kandidat; riwayat Git belum diverifikasi karena bukan repository Git.
- Hash SHA256 kedua migration sebelum/sesudah fix identik: fondasi 1278240F625E35330B99E52AB8600301959F28E4A92A39A324D7B906BFC25D07; Storage/RPC F725A54923E17F686608D60EB5CF23F09D51CD3F3BC5FF2100ACC21D3332988B. Ini pemeriksaan file lokal, bukan fingerprint database remote.
- dart format, flutter analyze, flutter test, build Android: tidak diulang; perubahan hanya tes SQL, regresi Node, dan dokumentasi, tanpa Dart/build/dependency/manifest.
- Tes Supabase RLS-01..22: **belum diverifikasi setelah fix**; eksekusi sebelumnya oleh pemilik gagal seperti dilaporkan. Agent belum memiliki koneksi SQL tepercaya. Docker tidak dipakai.
- Tes HTTP Storage RLS-19: **belum diverifikasi**; dua session akun khusus tes belum tersedia di config lokal.
Asumsi: pemilik menjalankan file suite yang sama dengan repository; query yang menunjukkan error cocok dengan CTE DELETE di file. Penerapan kedua migration/seed dicatat berdasarkan laporan pemilik, bukan tes independen.
Masalah tersisa: perlu menjalankan ulang suite SQL terbaru dan tes HTTP. Tidak menandai fase/fitur selesai.
Butuh tindakan pemilik: jalankan rollback; tersendiri jika transaksi masih gagal, lalu seluruh file suite terbaru sebagai postgres pada project development. Jangan ulang migration/seed dan jangan menonaktifkan RLS/trigger.
Referensi resmi: https://supabase.com/docs/guides/storage/schema/design dan https://supabase.com/docs/guides/storage/management/delete-objects (Storage tables adalah metadata; penghapusan objek memakai API). Changelog resmi diperiksa pada sesi ini; error managed guard dari pemilik menjadi bukti perilaku aktual project.

## Perbaikan assertion UPDATE guest — 2026-10-29 (format L.3)

Task: memperbaiki salah target kolom pada RLS-02 (requirement: RLS-02, NFR-TEST-001).
File diubah:
- supabase/tests/001_rls.test.sql: UPDATE guest memakai kolom biasa per tabel (full_name/name/title/sort_order/status/action), bukan id=id. Seluruh enam tabel tetap diuji dan SQLSTATE yang diharapkan tetap 42501.
- tools/tests/rls_update_contract.test.mjs: regresi statis untuk assignment identity dan mempertahankan cakupan enam target serta SQLSTATE.
- docs/PHASE_1_REPORT.md: hasil pemeriksaan dan batas verifikasi ini.
Migration/policy: tidak ada perubahan. GENERATED ALWAYS AS IDENTITY dan seluruh grant/RLS/trigger dipertahankan.
Akar masalah: UPDATE id=id pada admin_logs ditolak oleh validasi identity dengan 428C9 sebelum izin yang ingin diuji (42501). Ini kesalahan query tes, bukan alasan menerima sembarang exception atau mengubah proteksi kolom.
Verifikasi:
- Regresi sebelum fix: satu tes gagal, menangkap SET id=id lama.
- node --test tools/tests/rls_update_contract.test.mjs tools/tests/storage_sql_contract.test.mjs: setelah fix empat tes lulus, tanpa skip. Ini regresi statis, bukan tes backend.
- node tools/check_sql.mjs <parser-temp>/package: lulus; 140 statement suite SQL, migration tetap 104/40 statement. Hanya sintaks SQL PG17, bukan eksekusi atau kompilasi body PL/pgSQL.
- node tools/check_secrets.mjs: lulus, 63 file teks tanpa kandidat. Riwayat Git belum diverifikasi karena bukan repository Git.
- dart format/flutter analyze/flutter test/build Android: tidak diulang, karena tidak ada perubahan Dart/build/manifest/dependency.
- Tes database RLS-01..22 setelah fix: **belum diverifikasi**; pemilik perlu menjalankan ulang seluruh suite terbaru sebagai postgres di development. Error yang dikirim berisi satu assertion gagal; tidak dijadikan klaim bahwa tes lain sudah diverifikasi independen.
Asumsi: pesan error berasal dari versi suite yang memakai UPDATE id=id, sesuai isi file sebelum perbaikan.
Masalah tersisa: perlu hasil ulang pgTAP dan runner HTTP Storage; Fase 1 belum selesai, Fase 2 belum dimulai.
Butuh tindakan pemilik: rollback; tersendiri, ganti query lama dengan seluruh file suite terbaru, lalu Run sebagai postgres. Tidak perlu mengulang migration/seed atau mengubah RLS.

## Penundaan tes oleh pemilik — 2026-10-29

Instruksi terbaru pemilik: “by pass aja RLS test nya”. Ditafsirkan sebagai menunda eksekusi/verifikasi tes, bukan menonaktifkan RLS database, menghapus suite, menerima error sembarang, atau mengklaim tes lulus. RLS-01..22 dan HTTP Storage tetap belum diverifikasi; error terakhir 42P01 pada sesi SQL Editor belum terdiagnosis.

Pemilik mengizinkan pekerjaan implementasi berikutnya dilanjutkan dengan keterbatasan ini. Gate workflow sebelumnya yang mengharuskan semua tes fase lulus ditunda untuk melanjutkan pengembangan; bukti backend tetap wajib sebelum fitur terkait dinyatakan selesai/aman atau siap rilis (AI.md E-03/E-20/F-07). Tidak mengubah migration, policy, trigger, grant, atau file tes. Fase 1 tidak ditandai lulus.

Task: pencatatan penundaan verifikasi (NFR-TEST-001). File: laporan ini dan PRD. Migration/policy: tidak berubah. Verifikasi: dokumentasi status, tidak menjalankan/menandai ulang tes backend. Asumsi: penundaan dimaksudkan agar pengembangan dapat lanjut. Masalah tersisa: verifikasi SQL/Storage. Butuh keputusan: tidak ada untuk pencatatan penundaan ini.
