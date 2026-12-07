Task: Auth, role routing, profil, reset password (FR-AUTH-001..005, FR-PROFILE-001/002, FR-LEGAL-001)
File diubah: lib/features/auth/, lib/features/profile/, lib/features/legal/, lib/core/router/, core/config/auth_callback.dart, core/theme/, constants/, app.dart; test/auth* dan test/widget_test.dart. Lapisan repository menangani SDK; profil database menjadi sumber role; lifecycle memuat ulang profil; registrasi hanya mengirim nama pada metadata. Legal berupa draf atas instruksi pemilik, bukan teks hukum final.
Migration/policy: tidak ada perubahan; tidak menonaktifkan RLS.
Verifikasi (2026-10-29):
- dart format lib test: lulus; pemeriksaan seluruh repository diulang pada laporan frontend akhir.
- flutter analyze: lulus, No issues found.
- flutter test: 34 tes lulus. Termasuk HTTP loopback SDK reset, error generik, guard recovery, lifecycle profil/suspend, submit ganda, widget login/profil dan skala teks 130%.
- RLS-01..22: belum diverifikasi; ditunda pemilik, tanpa Docker. Tes backend bukan bagian bukti unit/widget.
- Build Android: belum diverifikasi untuk perubahan intent filter terbaru; dijalankan pada laporan frontend akhir.
Asumsi: callback development com.example.loopin://auth-callback telah disetujui pemilik. Email confirmation mengikuti konfigurasi server, tidak diubah agent.
Masalah tersisa: allowlist callback Supabase dan alur email pada Android belum diverifikasi; pembuatan profil/penolakan role metadata memerlukan tes backend. Penghapusan akun masuk Fase 6. Isi legal masih draf.
Butuh keputusan pemilik: identitas/kontak pengelola dan teks legal final sebelum rilis; tidak menghalangi layar katalog.
