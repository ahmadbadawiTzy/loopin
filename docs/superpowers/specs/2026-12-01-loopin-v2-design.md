# Desain implementasi Loopin V2

Gunakan wireframe V2 sebagai acuan hierarki katalog dan pertahankan alur marketplace yang sudah berjalan. Sumber data tetap Supabase.

## Matriks implementasi

| Area | Wireframe V2 | Aplikasi saat ini, dari source | Perubahan |
|---|---|---|---|
| Beranda | Hero, kategori, temuan terbaru, CTA jual | Hero, kategori, grid produk | Sesuaikan palet krem/pink, hierarki, dan CTA yang terhubung ke Jelajah serta Jual |
| Katalog | Pencarian, kategori, filter cepat, grid responsif | Jelajah dengan pencarian dan filter lanjutan, grid dua kolom | Tambah filter cepat, gabungkan pencarian dan filter pada kueri, adaptasikan jumlah kolom |
| Kartu produk | Bidang foto dominan, nama, harga, kondisi, ikon hati | Foto dari listing Supabase, informasi produk | Tata ulang kartu dan tambahkan kontrol Wishlist |
| Detail | Kartu menjadi titik masuk produk, tanpa layar detail tersendiri | Galeri, status, harga, informasi penjual dan transaksi | Selaraskan visual dan tambahkan kontrol Wishlist |
| Wishlist | Ikon hati, hitungan dan filter sementara | Belum tersedia | Sediakan halaman tersendiri, hitungan, akses detail dan hapus |
| Navigasi | Header dengan pencarian, Jelajahi, Jual, Wishlist | GoRouter dengan lima tujuan di bottom bar | Tambahkan akses Wishlist di header katalog dan pertahankan alur navigasi yang ada |

## Pendekatan

Gunakan tabel Wishlist di Supabase agar data terikat akun dan dapat diakses kembali setelah aplikasi ditutup atau pengguna berganti perangkat. Penyimpanan lokal lebih cepat disiapkan dan bisa dipakai pengunjung, tetapi memerlukan solusi sinkronisasi dan pemisahan akun. Katalog tetap dapat dijelajahi oleh pengunjung. Kontrol Wishlist mengarahkan pengunjung ke login, mengikuti pola route yang memerlukan akun.

## Perilaku dan data

- Tambahkan pasangan `user_id` dan `product_id` sebagai primary key yang merujuk akun dan produk. Gunakan kebijakan RLS per akun untuk baca, tambah, dan hapus. Hapus relasi saat akun atau produk induknya dihapus.
- Repository memuat relasi Wishlist dan data produk yang masih diizinkan oleh RLS. Harga, kondisi, foto, dan status berasal dari record produk saat daftar dimuat. Relasi dengan produk yang sudah tak terlihat tetap bisa dihapus tanpa mengungkap detailnya.
- Riverpod mengikat data ke sesi akun aktif. Tombol menunggu konfirmasi server dan menahan ketukan ganda pada produk yang sama. Gagal simpan mempertahankan status sebelumnya dan menampilkan feedback. Halaman Wishlist mendukung muat ulang, keadaan kosong, dan coba lagi.
- Foto memakai URL unggahan penjual dari `product_images`. Pertahankan rasio yang konsisten dan tampilkan fallback informatif ketika URL kosong atau gagal. Verifikasi foto per listing memerlukan akses katalog development. Gunakan foto yang cocok dan berizin jika inventaris tersebut perlu dilengkapi.
- Gunakan Material Icons dengan tooltip untuk tindakan tanpa label. Pertahankan kontrol jual dan transaksi yang berfungsi. Elemen dekoratif, label promosi contoh, dan statistik contoh tidak masuk ke UI.
- Bagian katalog memakai susunan satu hingga beberapa kolom sesuai ruang, SafeArea dan scroll. Tombol hati, loading, error dan empty state harus terbaca dengan pembaca layar.

## Verifikasi

1. TDD untuk simpan, duplikat, hapus, buka ulang, kegagalan jaringan, dan isolasi saat ganti akun.
2. Tes repository, state, widget, dan navigasi, termasuk alur katalog → Wishlist → detail → hapus serta fallback gambar.
3. Verifikasi schema dan RLS di Supabase development, termasuk akses produk yang berubah status.
4. Jalankan dependency resolution, analyze, seluruh tes, dan build Android APK. Cek UI dan foto pada beberapa ukuran sebelum menyatakan selesai.

Salinan workspace ini tidak memiliki metadata Git, direktori migration Supabase yang disebut di dokumentasi, ataupun konfigurasi development. Periksa schema development sebelum menerapkan migration dan gunakan identifier yang sesuai schema. Android belum terdeteksi oleh Flutter saat pemeriksaan awal.
