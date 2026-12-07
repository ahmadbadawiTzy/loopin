# Laporan langkah awal dan Fase 0 — 2026-10-27

Task: Audit sumber, pemetaan wireframe, keputusan produk dan verifikasi scaffold setup (requirement: NFR-MNT-001, NFR-SEC-002; PRD M Fase 0).

Status terkini 2026-10-28: **Fase 0 setup lulus pemeriksaan yang relevan**; lihat tindak lanjut di akhir. Catatan 2026-10-27 di bawah adalah hasil historis, bukan status terkini. Fase 1 dimulai setelah laporan pemeriksaan ini.

File diubah:
- docs/PRD.md: fakta project 0.1, DD-14–25, status OQ/asumsi serta alasan field kota sesuai transaksi langsung.
- docs/WIREFRAME_MAPPING.md: 16 layar ke requirement, delapan layar tidak dipakai, adaptasi dan rancangan layar tambahan; status desain bukan status implementasi.
- docs/PHASE_0_REPORT.md: bukti dan keterbatasan pemeriksaan.
- README.md: mengganti klaim setup selesai tanpa bukti dengan tautan laporan, pemetaan, dan kewajiban mengganti applicationId.
- lib/main.dart: delegasi inisialisasi ke core/config; log kegagalan generik tanpa exception/stack mentah.
- lib/core/config/supabase_bootstrap.dart: titik inisialisasi Supabase sesuai AI.md D.1/D-01.
- test/app_config_test.dart: konfigurasi kosong, placeholder, dan konfigurasi sintetis terisi; tidak membuat koneksi backend.
- .gitignore: menambahkan .pubcache/ karena cache lokal aktual memakai nama ini.
- android/app/build.gradle.kts: komentar applicationId sementara wajib diganti sebelum rilis; tidak mengubah nilai ID/build/signing.

Migration/policy: tidak ada. Folder migrations/tests sudah ada dengan .gitkeep, seed masih komentar; tidak ada SQL/auth/remote/produksi yang dijalankan atau diubah. AndroidManifest.xml tidak diubah. Tidak ada dependency ditambah/di-upgrade. Scaffold platform yang sudah ada dipertahankan.

Verifikasi:
- Baca AI.md dan PRD.md sampai akhir; periksa seluruh 12 file Dart awal, pubspec/lock, android/build/manifest, config, lint, .gitignore, supabase dan README.
- Wireframe: manifest root 16 gzip berhasil diekstrak read-only ke temp di luar repo, manifest anak/runtime/template berhasil dibaca seluruhnya. Semua 16 layar dapat dibaca. Gaya/layout diperiksa melalui template dan CSS; interaksi visual runtime belum diuji. Sumber tidak ditulis. SHA256 sumber: E066CB0ABFAC0F54BE813EAEA14B5F08B7F58F2EACD0E26BEC59B25F45B7BEE2.
- flutter --version: Flutter 3.47.5 stable; Dart 3.13.4. Cache metadata SDK sesuai output command.
- dart format --output=none --set-exit-if-changed .: lulus, 14 file, 0 berubah. Percobaan awal tanpa akses SDK ditolak sandbox; diulang dengan izin. Pemeriksaan pertama setelah penambahan test menemukan format; sudah diformat dan diperiksa ulang lulus.
- flutter analyze: lulus, No issues found (11,3 detik pada pemeriksaan setelah perubahan bootstrap).
- flutter test: lulus 4 tes: 3 AppConfig dan 1 widget splash yang sudah ada. Ini bukan tes autentikasi/role/backend.
- rg Supabase.instance/SupabaseClient/Supabase.initialize lib: satu hasil inisialisasi pada core/config/supabase_bootstrap.dart. Tidak ada panggilan widget langsung ke Supabase.
- supabase test db, RLS-01..22: **belum diverifikasi**; Supabase CLI dan Docker tidak ditemukan di PATH, migration/pgTAP belum dibuat (Fase 1). Tidak ada klaim fondasi RLS siap dan tidak mulai UI fitur baru.
- Build Android: flutter build apk --debug → lulus, build/app/outputs/flutter-apk/app-debug.apk. Menggunakan PUB_CACHE=D:\devtools\pub-cache, TMP/TEMP=D:\devtools\pubtmp, GRADLE_USER_HOME=D:\devtools\.gradle sesuai konfigurasi mesin pada README. Peringatan build: flutter_image_compress_common masih menerapkan Kotlin Gradle Plugin; kompatibilitas Flutter mendatang belum diverifikasi, tidak melakukan upgrade dependency.
- Scan secret working tree: skrip Node read-only memeriksa 48 file teks source/config/dokumentasi dengan pola secret key sb_secret_, JWT, private key dan assignment password/service_role/api_secret; tidak ada kandidat. Cache/generated/build/runtime wireframe dikecualikan, sehingga hasil ini bukan audit semua byte APK atau pemindai secret lengkap. Gitleaks tidak tersedia.
- Scan riwayat Git: **belum diverifikasi**, folder bukan repository Git (git status gagal dengan not a git repository); tidak ada riwayat untuk dipindai. Tidak melakukan git init/commit/push.
- Koneksi Supabase, alur startup dengan backend nyata, emulator/perangkat, tes offline/auth/integration: **belum diverifikasi**, konfigurasi lokal sudah diisi, namun koneksi remote tidak diuji dan fitur belum dibuat.

Asumsi yang diambil:
- File Wireframe LOOPIN.html adalah sumber yang dimaksud path tanpa ekstensi dari pemilik; judul dan 16 layar cocok.
- Scaffold yang sudah ada adalah pekerjaan lokal yang perlu dipertahankan, bukan bukti fase selesai.
- Tes config menguji kelengkapan sesuai perilaku sekarang, bukan validitas key/URL terhadap backend.
- Tema tosca scaffold berbeda dengan wireframe monokrom; tercatat pada mapping dan penyesuaian UI ditunda sampai prasyarat fondasi dipenuhi.

Masalah/keterbatasan tersisa:
- Setup CLI Supabase, config.toml lokal, Docker dan pengujian database lokal belum tersedia; belum memulai Fase 1.
- config/dev.json sudah dibuat dari nilai pemilik; status project development/production belum dikonfirmasi dan koneksi belum diuji.
- Default release signing masih menggunakan debug key dari scaffold; belum siap rilis, ditangani Fase 6 bersama applicationId final/keystore/legal/perangkat.
- Pembersihan objek Storage untuk hapus akun dengan SECURITY DEFINER perlu desain/tes. Menghapus metadata SQL saja tidak membuktikan berkas fisik terhapus. Keputusan mekanisme dari pemilik dipertahankan.
- Tidak menandai acceptance criteria fitur atau checklist MVP selesai.

Butuh keputusan/tindakan pemilik:
- Konfirmasi project yang diberikan adalah development sebelum verifikasi koneksi remote.
- Lingkungan CLI/Docker perlu disiapkan untuk menyelesaikan setup dan menjalankan tes database; tidak menyentuh remote sebagai pengganti.
- Tidak meminta akun admin, keystore, perangkat fisik, atau teks legal pada fase ini; kebutuhan tersebut tetap untuk fase terkait.

## Tindak lanjut konfigurasi lokal — 2026-10-27

Task: menyimpan konfigurasi dari balasan pemilik (requirement: NFR-MNT-001, NFR-SEC-002).
File diubah: config/dev.json (lokal, dikecualikan Git), docs/PRD.md (fakta config), docs/PHASE_0_REPORT.md (status dan hasil pemeriksaan).
Migration/policy: tidak ada; tidak ada request jaringan atau perubahan remote.
Verifikasi: JSON berhasil diparse, URL HTTPS valid secara sintaks, prefix sb_publishable_ sesuai, aturan config/*.json dan pengecualian template ada di .gitignore. Nilai key tidak disalin ke dokumentasi.
Pemindaian konfigurasi: dua field sesuai template; key berprefix publishable, bukan secret; validitas key terhadap server belum diverifikasi. Pemindaian riwayat Git belum diverifikasi karena tidak ada repository Git pada pemeriksaan awal.
Format/analyze/flutter test/build Android: tidak diulang untuk perubahan JSON lokal dan dokumentasi; hasil sebelumnya tetap historis, bukan verifikasi build memakai config baru.
Asumsi: koma dan markup tautan pada balasan pemilik adalah pemisah pesan, bukan bagian URL.
Masalah tersisa: koneksi backend dan RLS-01..22 belum diverifikasi; CLI/Docker belum tersedia berdasarkan pemeriksaan sebelumnya.
Butuh keputusan pemilik: konfirmasi project ini development sebelum koneksi remote diuji. Fase 1 belum dimulai.

## Penutupan setup — 2026-10-28

Task: menyelesaikan setup CLI dan memverifikasi konfigurasi development (NFR-MNT-001, NFR-SEC-002).
File diubah: supabase/config.toml (hasil init lokal, bukan konfigurasi remote), .gitignore (state CLI), tools/check_secrets.mjs (pemindaian kandidat), laporan ini dan PRD (status aktual).
Migration/policy: belum ada pada saat penutupan Fase 0; tidak ada konfigurasi Auth remote yang diubah.
Verifikasi:
- CLI Supabase 2.122.0 terpasang di D:/devtools/supabase-2.122.0/bin/supabase.exe; SHA256 arsip cocok checksums.txt rilis resmi; --version lulus. supabase init --yes lulus.
- Backend yang dikonfirmasi pemilik sebagai development: GET /auth/v1/health HTTP 200; GET /rest/v1/categories?select=id&limit=0 HTTP 404 PGRST205 (tabel belum ada). GET root REST HTTP 401 Secret API key required: endpoint root tidak dipakai sebagai tes key client, tidak meminta secret. Tidak ada operasi tulis remote.
- dart format --output=none --set-exit-if-changed . lulus: 14 file, 0 berubah.
- flutter analyze lulus: No issues found (52,1 detik).
- flutter test lulus: empat tes (AppConfig dan splash).
- flutter build apk --debug --dart-define-from-file=config/dev.json lulus (82 detik); APK tersedia. Peringatan KGP flutter_image_compress_common tetap ada; tidak upgrade SDK/dependency.
- node tools/check_secrets.mjs lulus: 52 file teks, tanpa kandidat. Riwayat Git belum diverifikasi karena bukan repository Git. Ini pemindaian pola, bukan klaim audit lengkap.
- RLS-01..22 belum diverifikasi: merupakan pemeriksaan Fase 1, bukan bukti setup Fase 0. Docker tidak dipasang/dipakai sesuai instruksi pemilik; WSL juga belum terpasang. Supabase remote belum dimigrasi.
Asumsi: config.toml default dari CLI hanya disimpan untuk struktur project/CLI; tidak dipakai memulai layanan lokal atau memperbarui konfigurasi auth remote.
Keterbatasan: APK debug belum diuji perangkat; fitur MVP belum ada; backend sehat tidak membuktikan RLS.
Butuh keputusan pemilik: tidak ada untuk menutup setup. Eksekusi migration/tes remote pada Fase 1 akan memerlukan SQL Editor atau koneksi database tepercaya milik pemilik; publishable key tidak cukup.
