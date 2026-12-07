# Loopin onboarding and performance design

## Audit dan baseline

Flutter memakai GoRouter, Riverpod, Supabase dan SharedPreferences transitif untuk sesi. Splash mengarahkan ke Beranda setelah 1.800 ms. Aplikasi sebelumnya tidak menyimpan penanda kunjungan umum, sehingga guest lama yang tidak punya data lokal bisa identik dengan instalasi baru. Katalog dan Wishlist menggunakan grid lazy. Thumbnail katalog meminta gambar asli dari cache manager dan belum membatasi ukuran decode berdasarkan lebar kartu. Setiap tombol Wishlist berlangganan seluruh notifier. Tidak ditemukan referensi CupertinoIcons atau mocktail dalam kode aplikasi dan tes. Bukti yang diperlukan sebelum menghapus adalah hasil pencarian, dependency resolution dan seluruh tes.

APK debug terakhir sekitar 165 MiB dari build universal. Perbandingan ukuran memakai APK release dengan ABI yang sama dan AAB dari konfigurasi yang sama. Frame, startup dan memori memerlukan perangkat dan skenario yang sama.

## Onboarding

Carousel tiga halaman mengangkat pencarian barang preloved, Wishlist, dan penjualan. Gunakan Material Icons, palet Loopin, teks Indonesia, PageView dan transisi singkat yang menghormati pengaturan reduced motion. Sediakan Lewati, Lanjut dan Mulai serta indikator halaman yang dapat dibaca teknologi asistif. Simpan status per instalasi, pertahankan sesi dan lanjutkan ke Beranda. Deep link dan rute autentikasi tetap dikelola router yang ada.

## Pilihan rollout

- Rilis langsung. Sesi tersimpan dan penanda yang bisa dibuktikan menandai pengguna lama. Guest lama tanpa penanda mungkin melihat carousel sekali.
- Rilis persiapan, direkomendasikan. Simpan penanda kunjungan tanpa menunjukkan carousel. Aktifkan carousel pada rilis berikutnya bagi instalasi tanpa sesi atau penanda. Guest lama yang melewati rilis persiapan masih dapat melihat carousel sekali.
- Hanya aktifkan saat platform bisa membuktikan instalasi baru. Lindungi guest lama dengan melewati onboarding bila status instalasi tidak diketahui. Cakupan onboarding lebih sempit.

## Tahap implementasi

1. Uji kebijakan first launch, skip, selesai, sesi lama, startup ulang, deep link, dan kegagalan penyimpanan. Implementasikan kebijakan yang disetujui.
2. Uji swipe, navigasi tombol, teks diperbesar dan reduced motion. Implementasikan carousel dengan komponen Flutter dan tema Loopin.
3. Batasi decode thumbnail katalog sesuai ruang fisik. Uji fallback gambar dan interaksi. Gunakan seleksi state Wishlist agar tombol lain tidak ikut rebuild saat produk berbeda berubah.
4. Tinjau dependency yang tidak dipakai dan ukur release sebelum dan sesudah dengan flag identik. Jalankan analyze, semua tes dan pemeriksaan regresi.

## Keputusan rollout

Rilis persiapan hanya mencatat flag lokal `loopin.has_visited` setelah frame pertama. Rilis berikutnya menampilkan carousel di jalur Splash normal hanya jika flag belum ada, sesi autentikasi yang dipulihkan tidak tersedia, dan pembacaan preferensi berhasil. Sesi aktif langsung mengikuti alur Beranda. Deep link dan callback login tetap mengikuti router. Guest lama yang tidak menjalankan rilis persiapan, menghapus data, berganti perangkat, atau memakai profil browser berbeda mungkin melihat onboarding. Flag lokal bukan identitas instalasi permanen.

## UI dan alur yang menunggu persetujuan

| Halaman | Judul | Isi | Ikon |
|---|---|---|---|
| 1 | Temukan fashion preloved | Cari pakaian dan aksesori sesuai kategori, ukuran, dan harga. | Pencarian |
| 2 | Simpan yang kamu suka | Tambahkan temuan ke Wishlist agar mudah ditemukan kembali setelah masuk. | Hati |
| 3 | Beri pakaian kesempatan baru | Unggah foto dan detail produk untuk mulai menjual setelah masuk. | Tambah produk |

Pada layar sempit, konten menggunakan satu kolom dengan scroll bila diperlukan. Palet krem dan pink Loopin, teks gelap, tombol Material, serta indikator tiga halaman menjaga konsistensi dengan Beranda. Lewati tersedia pada halaman 1–2. Lanjut menavigasi satu halaman. Mulai di halaman 3 serta Lewati menyimpan flag kemudian menuju Beranda. Swipe juga mengubah halaman. Jika penyimpanan gagal, pengguna tetap bisa masuk dan flag dicoba kembali ketika memungkinkan. Kurangi atau hilangkan animasi sesuai preferensi aksesibilitas sistem.
