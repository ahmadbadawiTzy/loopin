# Pemetaan Wireframe Loopin

Diperiksa 2026-10-27. Sumber: docs/wireframe/Wireframe LOOPIN.html (ekstensi .html, isi bundle JS). File sumber tidak diubah. Manifest root berisi 16 dokumen gzip; manifest setiap dokumen berisi runtime JS dan template JSON. Seluruh 16 template, teks layar, dan CSS berhasil dibaca, tanpa layar tak terbaca. Ekstraksi hanya ke C:\Users\LENOVO\AppData\Local\Temp\loopin-wireframe-l08fUE (artefak sementara, bukan dependency project). Pemeriksaan ini membaca struktur/layout sumber, bukan mengklaim interaksi runtime telah diuji.

Status di tabel berarti keputusan pemakaian desain, **bukan status implementasi**. Requirement ID lama di catatan wireframe tidak digunakan sebagai ID PRD baru.

| Layar asli (judul manifest) | Requirement PRD | Status dan adaptasi/alasan |
|---|---|---|
| Pengunjung Beranda | FR-HOME-001, FR-CATALOG-001..004, FR-NAV-001..002 | Diadaptasi: header LOOPIN, pencarian+Masuk, chip, grid dua kolom; publik hanya available+approved+penjual active; navigasi baru. |
| Pembeli Beranda | FR-HOME-001, FR-CATALOG-001..004, FR-NAV-001 | Diadaptasi: komponen grid sama; hapus seluruh ikon hati; satu role user untuk pembeli/penjual. |
| Pengunjung Detail Produk | FR-PRODUCT-001/005, FR-WA-001, FR-REPORT-001 | Diadaptasi: foto dominan, harga, atribut, penjual; hapus hati/ongkir/Pesan. CTA Hubungi Penjual meminta login dan kembali ke produk; kontak hanya lewat RPC; tambahkan disclaimer, kota, deskripsi/catatan kondisi, galeri, tanggal dan Laporkan sesuai hak akses. |
| Pengunjung Login Daftar | FR-AUTH-001..005, FR-LEGAL-001 | Diadaptasi: tab Masuk/Daftar, field dan konfirmasi email; nama 2–60; persetujuan/tautan legal; lupa password menuju layar baru; role dari profil database. |
| Pembeli Favorit | PRD K, DD-15/16 | Tidak dipakai: favorit di luar MVP, termasuk ikon hati. |
| Pembeli Checkout | PRD A.7, F.5, K, DD-14 | Tidak dipakai: tanpa checkout/COD/ongkir/data penerima. |
| Pembeli Pesanan | PRD F.5, K, DD-14/15 | Tidak dipakai: Pesanan (Pembelian), tanpa order management. |
| Pembeli Detail Pesanan | PRD F.5, K, DD-14/15 | Tidak dipakai: Detail Pesanan, tanpa status pembayaran/pengiriman. |
| Semua Akun Profil | FR-PROFILE-001..002, FR-AUTH-003/006, FR-LEGAL-001 | Diadaptasi: nama 2–60, email read-only, tambah nomor WhatsApp+kota+hapus akun+legal; simpan dan konfirmasi keluar. Avatar hanya placeholder wireframe, bukan fitur upload avatar baru. Bantuan belum dibuat karena di luar requirement. |
| Penjual Produk Saya | FR-MYPROD-001, FR-PRODUCT-003/004/006 | Diadaptasi: daftar foto+harga+aksi; filter Semua/Tersedia/Terjual/Disembunyikan; status dan badge moderasi terpisah, alasan pemilik; tanpa Reserved/locking sold; available dapat dipulihkan; hapus permanen dengan konfirmasi. |
| Penjual Form Produk | FR-PRODUCT-002/003/005, FR-IMAGE-001 | Diadaptasi: 1–5 foto, kategori/ukuran/kondisi, harga; judul 3–80, deskripsi 10–1000; tanpa ongkir/Draft. Simpan mengirim available+pending; tambah catatan ukuran/kondisi, progres dan retry unggah. |
| Penjual Detail Produk | FR-PRODUCT-001/003/004/006, FR-MYPROD-001 | Diadaptasi: galeri dominan dan Kelola; tanpa ongkir/Reserved/soft delete; edit, status dan hapus permanen sesuai ownership, konfirmasi dan moderasi ulang. Tampilkan dua badge dan alasan moderasi; tanpa kontak diri sendiri. |
| Penjual Pesanan Penjualan | PRD F.5, K, DD-14/15 | Tidak dipakai: Pesanan (Penjualan), transaksi langsung lewat WhatsApp. |
| Penjual Detail Pesanan | PRD F.5, K, DD-14/15 | Tidak dipakai: Detail Pesanan (Penjual), tanpa kurir/resi/pencatatan COD. |
| Pengelola Kategori dan Job | FR-ADM-001..010, PRD K, DD-19 | Tidak dipakai: layar Kategori & Job lama untuk pengelola eksternal/job pesanan. Kategori admin baru tetap wajib melalui layar dalam aplikasi dan RPC tepercaya sesuai FR-ADM-007. |
| Pengelola Koreksi dan Keluhan | PRD K, FR-ADM-008, DD-19 | Tidak dipakai: koreksi pembayaran/keluhan order lama di luar cakupan. Laporan konten dirancang terpisah sesuai FR-REPORT-001 dan FR-ADM-008. |

## Acuan komponen dan gaya

Template memakai canvas referensi 390×844, putih (#fff), teks #222, system sans-serif, ukuran dasar 14 dan line-height 1.35. Header/bottom nav berborder 2 px #333, padding header 10×14, isi 14, jarak 8/10/12. Kartu border 2 px #555 padding 8, grid dua kolom; gambar placeholder abu bergaris (bukan aset produk final). Field border #666 radius 4, tombol radius 4 tinggi minimal 48, tombol utama #222/putih; chip pill border #555, aktif gelap/putih. Label kecil 11–12, judul produk 18; catatan berlatar #fff6e0 dengan border putus amber. Tag pengunjung netral, pembeli biru, penjual amber, pengelola ungu.

Implementasi kelak memakai Material 3 dan token terpusat dengan gaya tersebut. Role produk tetap user/admin, bukan role pembeli/penjual baru. Canvas tidak dikunci: gunakan scroll/responsif dan dukungan font 130%; catatan teknis wireframe tidak disalin sebagai teks UI. Tema tosca di scaffold aktual adalah asumsi lama yang belum mengikuti sumber ini; penyesuaian tema/UI ditunda sampai fondasi Fase 1 dilaporkan. Tidak ada layar fitur baru diimplementasikan pada Fase 0.

## Pilihan layar PRD tambahan (rancangan, belum implementasi)

| Layar | Requirement | Pilihan visual dan alur |
|---|---|---|
| Jelajah + filter/sort | FR-CATALOG-001..004 | Search field berborder, tombol Filter/Urutkan, chip aktif, grid kartu yang sama dengan Beranda. Bottom sheet putih dengan judul, kategori aktif, multi-chip ukuran, dua field harga; Reset/Terapkan. Pilihan urut terbaru/harga naik/turun; pagination 20. |
| Reset password | FR-AUTH-004 | Header kembali dan form satu kolom seperti Login. Layar permintaan email dengan konfirmasi generik; layar password baru dan tombol Simpan, state tautan gagal/kedaluwarsa. Deep link/auth config menunggu persetujuan. |
| Laporkan | FR-REPORT-001 | Header kembali, ringkasan target dalam kartu border, pilihan produk/penjual serta alasan radio, keterangan opsional maks 500, tombol Kirim dan konfirmasi. Tidak tampil untuk target sendiri/admin/guest; guest diarahkan login bila relevan. |
| Legal | FR-LEGAL-001 | Header kembali, judul dan teks scroll satu kolom; akses dari Daftar/Profil. Isi dan URL final disediakan pemilik pada Fase 6, tanpa teks hukum rekaan. |
| Dashboard admin | FR-ADM-001/002/009 | Shell admin terpisah dalam aplikasi, tag ungu, kartu statistik dua kolom, pintasan antrean/laporan; profil/keluar di menu. Login tetap satu halaman yang sama. |
| Daftar/detail moderasi | FR-ADM-003/004 | Search+chip filter, daftar kartu foto+dua badge; detail mengikuti galeri produk, data penjual dan alasan. Tombol aksi sesuai transisi, field alasan wajib dan dialog konfirmasi; tulis melalui RPC. |
| Pengguna admin | FR-ADM-005/006 | Search dan daftar kartu nama/email/status, detail dengan alasan suspend/reaktivasi; larangan suspend admin/diri sendiri ditegakkan backend. |
| Kategori admin | FR-ADM-007 | Daftar border dengan nama/slug/status, form tambah/ubah satu kolom, toggle aktif, konfirmasi hapus. Tanpa job pesanan. |
| Laporan admin | FR-ADM-008 | Filter status/tipe, daftar kartu, detail target/pelapor/alasan dan catatan tindak lanjut, tombol reviewed/resolved/dismissed sesuai transisi; pintasan moderasi/suspend. |
| Audit log opsional | FR-ADM-010 (Could) | Daftar read-only terbaru dengan chip filter aksi; tidak menaikkan prioritas Could menjadi Must. |
| State bersama dan dialog | FR-NAV-002, PRD I.4 | Loading, empty, error+retry, offline; dialog konfirmasi dengan konsekuensi jelas dan tombol terkunci saat proses. Disclaimer transaksi di detail; alasan moderasi khusus pemilik pada Produk Saya/detail. |

Navigasi user final: Beranda · Jelajah · Jual · Produk Saya · Profil. Guest dapat menjelajah; aksi terproteksi meminta login. Navigasi admin: Dashboard · Produk · Laporan · Pengguna · Kategori, profil/keluar melalui menu.
