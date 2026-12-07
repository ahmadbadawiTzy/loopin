# Loopin · Business Requirements Document

**Cakupan AS-IS:** operasi marketplace pakaian pre-loved yang tercermin pada aplikasi Loopin versi `1.0.1+2`, commit `e28b9a0`. Tujuan dan kebutuhan dirumuskan dari proses yang sudah tersedia. Audit tanggal 7 Desember 2026.

## 1. Ringkasan eksekutif dan latar belakang

Loopin mempertemukan individu yang ingin membeli dan menjual pakaian pre-loved. Marketplace menyediakan katalog, komunikasi terkait barang, pencatatan pesanan, dan alat moderasi. Pembeli membayar langsung melalui metode yang ditawarkan penjual. Penjual memeriksa bukti, mengirim barang, dan mencatat pengiriman. Pengelola menangani kualitas listing, perilaku pengguna, laporan, dan sengketa.

Nilai operasional Loopin adalah memberikan satu riwayat transaksi yang dapat dirujuk saat pembeli, penjual, atau pengelola perlu mengetahui posisi sebuah pesanan. Cakupan peran platform mengikuti ketentuan yang tampil pada halaman legal aplikasi. [Ketentuan aplikasi](../lib/features/legal/presentation/legal_page.dart) · [PRD](PRD.md)

## 2. Masalah dan tujuan bisnis

| Masalah operasional | Tujuan bisnis yang tercermin di Loopin |
| --- | --- |
| Pembeli perlu membandingkan barang pre-loved dengan ukuran, kondisi, dan harga yang beragam. | Membuat barang yang memenuhi syarat mudah ditemukan dan dibandingkan. |
| Barang yang sama dapat diminati beberapa pembeli, sementara transaksi berlangsung antarindividu. | Mencegah checkout ganda untuk satu barang dan memberi kejelasan mengenai status pesanan. |
| Pembayaran dan penyerahan terjadi di luar aplikasi, sehingga pihak yang bertransaksi membutuhkan bukti yang dapat dirujuk. | Mendokumentasikan pengajuan bukti, verifikasi penjual, resi, bukti kirim, dan penerimaan. |
| Listing bermasalah, perilaku pengguna, dan sengketa membutuhkan penanganan pengelola. | Memberi Admin sarana meninjau kasus, membatasi aktivitas yang bermasalah, dan mencatat keputusan yang diambil. |

## 3. Pemangku kepentingan

| Pihak | Kepentingan dan tanggung jawab |
| --- | --- |
| Customer | Menemukan barang sesuai kebutuhan, membayar langsung ke penjual, mengirim bukti, mengonfirmasi penerimaan, serta mengajukan sengketa jika diperlukan. |
| Seller | Menyajikan informasi barang, menyiapkan tujuan pembayaran, memeriksa transfer, mengirim barang, dan menangani pengembalian dana manual bila diperlukan. |
| Admin atau pengelola operasional | Meninjau kualitas katalog, status akun, kategori, laporan, dan sengketa. Memantau transaksi serta mencatat keputusan pengelolaan. |
| Penyedia pembayaran dan ekspedisi yang dipilih pengguna | Menjalankan transfer atau pengiriman di luar Loopin. Keterlibatan mereka tercermin dari metode bayar dan informasi kurir yang dicatat pengguna. |

## 4. Kebutuhan bisnis dan proses

| ID | Kebutuhan bisnis | Proses AS-IS dan hasil operasional |
| --- | --- | --- |
| BR-01 | Menyediakan tempat menemukan pakaian pre-loved yang tersedia. | Customer menjelajahi listing yang disetujui, mencari dan memfilter barang, membuka detail, serta menyimpan favorit. Seller melengkapi informasi dan foto listing sebelum proses moderasi. [Katalog](../lib/features/catalog/presentation/explore_page.dart) · [Tambah produk](../lib/features/product/presentation/add_product_page.dart) |
| BR-02 | Mencatat komitmen pembelian dan nilai yang harus dibayar. | Customer membeli langsung atau memilih barang di keranjang, memberi informasi penerima, dan melakukan checkout. Barang menjadi tidak tersedia untuk checkout berikutnya. Pesanan dan tagihan tercatat per barang dalam grup checkout. [Checkout](../lib/features/order/presentation/checkout_page.dart) · [Aturan transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) |
| BR-03 | Memastikan Seller dapat memeriksa bukti sebelum mengirim. | Customer membayar ke tujuan yang ditawarkan Seller dan mengajukan foto bukti. Seller menilai bukti, menyetujui pembayaran, atau menolak dengan alasan sehingga Customer dapat menindaklanjuti. [Antrean verifikasi](../lib/features/seller/presentation/seller_payment_verifications_page.dart) |
| BR-04 | Merekam pemenuhan pesanan dan hasil penerimaan. | Seller mengirim barang dan mencatat kurir, resi, serta bukti pengiriman. Customer melihat perkembangan dan mengonfirmasi barang diterima atau mengajukan sengketa yang memenuhi syarat. [Pengiriman](../lib/features/order/presentation/seller_shipment_page.dart) · [Detail pesanan](../lib/features/order/presentation/order_detail_page.dart) |
| BR-05 | Memfasilitasi komunikasi dan pemberitahuan antar pihak. | Customer dan Seller bertukar pesan dalam ruang per produk. Notifikasi di aplikasi memberi tahu penerima tentang percakapan dan kejadian transaksi yang relevan, serta membantu membuka konteksnya. [Chat](../lib/features/chat/presentation/chat_pages.dart) · [Notifikasi](../lib/features/chat/presentation/notifications_page.dart) |
| BR-06 | Menangani moderasi marketplace dan perilaku pengguna. | Admin meninjau listing, menangguhkan atau mengaktifkan kembali akun user, mengelola kategori, dan menindaklanjuti laporan atas produk atau pengguna. [Admin marketplace](../lib/features/admin/presentation) · [Aksi Admin](../supabase/migrations/20261207040000_atomic_admin_actions.sql) |
| BR-07 | Menetapkan hasil sengketa dan mencatat pengembalian dana bila diperlukan. | Admin meninjau bukti dan memutuskan penyelesaian atau pembatalan. Pembatalan pesanan berbayar dapat menunggu bukti transfer balik. Seller terkait mencatat bukti dari detail pesanan sehingga status refund menjadi terkonfirmasi. Aturan backend juga mengizinkan Admin aktif mencatat bukti. [Sengketa](../lib/features/admin/presentation/admin_reports_page.dart) · [Kontrak sengketa dan refund](../supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql) |
| BR-08 | Menyediakan kendali atas profil dan permintaan penghapusan akun. | Pengguna dapat mengubah profil serta meminta penghapusan dari aplikasi. Pesanan aktif harus diselesaikan sebelum penghapusan lanjut. Riwayat bisnis yang diperlukan dapat tetap disimpan setelah referensi pribadi dinetralkan. [Profil](../lib/features/profile/presentation/profile_page.dart) · [Proses penghapusan](../supabase/functions/delete-account/index.ts) |

## 5. Aturan bisnis dan kebutuhan operasional

- **Listing.** Produk masuk moderasi sebelum tampil dalam katalog publik. Listing harus memenuhi persyaratan foto, harga, dan informasi barang. Admin dapat mengubah hasil moderasi dan status akun user. Kategori yang masih dipakai produk tidak dapat dihapus.
- **Pembelian.** Pengguna tidak dapat membeli produk miliknya sendiri. Satu produk pada checkout mewakili satu unit dan satu pesanan. Tagihan per pesanan memasukkan harga barang, ongkir Rp15.000, dan biaya layanan Rp2.500 sesuai tarif tetap yang saat ini berlaku di kode. Tenggat pembayaran 24 jam.
- **Pembayaran.** Seller menyediakan tujuan pembayaran dan meninjau bukti. Nominal bukti harus sama dengan tagihan. Pesanan baru siap dikirim setelah verifikasi yang sesuai. Penolakan membutuhkan alasan yang dapat dilihat pembeli.
- **Pengiriman dan penutupan.** Seller mencatat resi dan tiga bukti foto. Customer memberikan konfirmasi penerimaan atau membuka sengketa ketika syaratnya terpenuhi. Admin meninjau bukti dan keputusan penutupan dicatat bersama riwayat transaksi.
- **Pembatalan dan refund.** Customer dapat membatalkan pada tahap menunggu pembayaran yang didukung. Pembatalan melalui sengketa dapat memerlukan refund dari Seller. Dana dikembalikan melalui metode eksternal dan bukti transfer balik dicatat secara manual.
- **Pengawasan operasional.** Admin menggunakan dashboard untuk melihat antrean moderasi, laporan, dan sengketa. Seller memantau antrean verifikasi serta pesanan masuk. Peserta memeriksa notifikasi in-app. Implementasi tidak menetapkan jadwal kerja atau SLA pemeriksaan.

[Operasi transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) · [Aksi Admin](../supabase/migrations/20261207040000_atomic_admin_actions.sql) · [Resolusi sengketa](../supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql)

## 6. Ukuran keberhasilan dan pengawasan

| Indikator yang tersedia pada dashboard | Pemakaian operasional |
| --- | --- |
| Produk `pending` | Mengukur jumlah listing yang menunggu moderasi. |
| Produk `approved` | Mengukur jumlah listing yang telah disetujui. |
| Akun `active` | Menghitung akun dengan status aktif, tanpa mengukur frekuensi penggunaan. |
| Jumlah pesanan | Mengukur volume pesanan yang tercatat, termasuk berbagai status. |
| Laporan `pending` | Mengukur antrean laporan yang masih menunggu tindak lanjut. |
| Sengketa `open` atau `under_review` | Mengukur kasus yang masih terbuka untuk penanganan. |

Indikator di atas merupakan hitungan yang ditampilkan aplikasi. Target, baseline kinerja, periode pengukuran, dan ambang SLA bisnis belum ditetapkan dalam implementasi yang diaudit. [Dashboard Admin](../lib/features/admin/presentation/admin_dashboard_page.dart) · [Sumber hitungan](../lib/features/admin/data/admin_repository.dart)

## 7. Batasan, risiko, dan asumsi operasional

| Jenis | Dampak pada bisnis |
| --- | --- |
| Batasan tanggung jawab pembayaran | Pemindahan dana bergantung pada pembeli, penjual, dan metode eksternal. Status verifikasi merekam keputusan Seller. Status refund merekam bukti pengembalian yang diajukan. |
| Batasan ongkir dan pengiriman | Tarif yang tercatat bersifat tetap dalam checkout. Resi diisi Seller, sehingga biaya atau perkembangan pengiriman aktual dapat berbeda dari informasi yang tercatat. |
| Risiko bukti keliru atau tidak lengkap | Pemeriksaan pembayaran dan sengketa bergantung pada ketepatan informasi serta kualitas bukti yang diunggah. Bukti dan kronologi tersedia untuk ditinjau saat terjadi perselisihan. |
| Risiko pesanan atau penanganan tertunda | Kecepatan proses bergantung pada tindakan para pihak. Fungsi backend untuk kedaluwarsa dan penyelesaian otomatis tersedia, tetapi jadwal aktif belum terverifikasi. |
| Asumsi operasional yang melekat pada alur | Seller menyediakan tujuan pembayaran yang dapat digunakan. Customer menggunakan alamat dan kontak penerima yang benar. Pihak yang bertransaksi memiliki akses ke kanal pembayaran dan pengiriman eksternal. |
| Batas pengukuran | Dokumentasi merangkum operasi yang terlihat di kode dan metadata Dev. Angka penggunaan, target bisnis, dan konfigurasi produksi membutuhkan sumber operasional tersendiri. |

[Ketentuan Loopin](../lib/features/legal/presentation/legal_page.dart) · [Kriteria produk dan kontrak teknis](PRD.md) · [Diagram proses](UML/README.md)
