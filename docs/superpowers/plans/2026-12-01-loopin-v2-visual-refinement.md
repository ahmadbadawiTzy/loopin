# Loopin V2 Visual Refinement Implementation Plan

> **For agentic workers:** Use Superpowers Executing Plans and TDD for behavior and layout regression.

**Goal:** Samakan hierarki katalog Flutter dengan wireframe V2 dan tampilkan awal katalog lebih cepat pada ponsel.
**Architecture:** Pertahankan Riverpod, GoRouter, repository Supabase, dan komponen Flutter yang ada. Ubah presentasi katalog.
**Tech Stack:** Flutter, Material, Riverpod, GoRouter.
**Spec:** docs/wireframe/loopin_wireframe_v2.html

## Desain yang diajukan

| Wireframe V2 | Implementasi sekarang | Perubahan yang diajukan |
|---|---|---|
| Logo, pencarian kapsul, hati dan jumlah simpan | Logo resmi dan akses Wishlist di AppBar. Pencarian membuka Jelajah | Pertahankan logo dan alur. Rapikan jarak dan bentuk pencarian mengikuti wireframe |
| Hero peach, heading dua baris, aksen pink dan CTA | Hero peach dengan judul tunggal dan dua tombol sejajar | Pakai judul dua baris dan aksen pada “round.”, ringkas deskripsi, gunakan satu CTA utama dan akses Jual di banner bawah. Target 175–205 dp pada lebar 360–430 dp dan skala teks normal. Biarkan tinggi mengikuti konten untuk aksesibilitas |
| Kategori berbentuk kartu dengan ikon pastel | ChoiceChip horizontal | Ubah menjadi kartu kategori pastel yang tetap memakai kategori dan state filter backend. Tiga kolom pada ponsel bila label muat |
| Filter pil putih dan aktif gelap | Chip Material horizontal | Terapkan warna aktif arang dan bentuk pil. Pertahankan callback dan kombinasi filter saat ini |
| Dua produk per baris pada ponsel. Foto menyentuh tepi kartu | Grid adaptif berbasis lebar maksimum, padding di sekeliling foto | Dua kolom pada lebar yang memungkinkan. Foto memenuhi lebar kartu, hati mengambang, metadata di bawah. Pertahankan decode sesuai lebar, data asli, kondisi, ukuran, harga dan lokasi |
| Banner jual hijau setelah katalog | Akses Jual ada di hero dan bottom navigation | Banner memakai route Jual yang sama. Bottom navigation tetap tersedia |
| Pita promosi, ilustrasi emoji, tiga kartu promosi dan footer web | Flutter memiliki bottom navigation, katalog nyata, dan layar legal | Bawa struktur yang punya fungsi di aplikasi. Gunakan ikon Material pada kategori dan bentuk warna hero yang ringan. Pertahankan fitur layar legal melalui alur yang ada |

### Pendekatan

Refinemen komponen katalog memberi perubahan visual langsung sambil mempertahankan alur asli. Menyalin seluruh halaman HTML ke aplikasi akan menduplikasi navigasi marketplace dan interaksi katalog. Gunakan refinemen pada Beranda, Jelajah dan kartu bersama yang juga dirender di Wishlist. Detail produk tetap memakai struktur transaksi Flutter karena wireframe tidak menyediakan layar detail.

## Langkah dan verifikasi

1. Buat tes layout untuk hero pada lebar 320, 390 dan 920 dp serta skala teks besar. Tetapkan tinggi hero dan uji bahwa CTA Jelajah membuka route existing.
2. Ubah section Beranda, kartu kategori dan banner Jual. Uji filter kategori dan akses Jual dari callback existing.
3. Selaraskan chip dan kartu. Uji kartu sempit, kondisi dan ukuran, tap detail dan status Wishlist. Pertahankan lazy grid serta batas decode gambar.
4. Jalankan analyze, tes widget dan regresi, lalu build Android release. Pasang di Xiaomi dan bandingkan screenshot Beranda atas, katalog dan CTA bawah dengan referensi HTML. Periksa pengguliran, aksesibilitas dan tampilan lebar melalui pengujian widget.
5. Review hasil dan laporkan adaptasi, batas pengujian serta lokasi APK. Performa runtime memerlukan pengukuran perangkat yang sebanding.

## Baseline visual di perangkat

Screenshot dari Xiaomi memperlihatkan hero setinggi sekitar 280 piksel pada pratinjau selebar 374 piksel. Tombol Jual memakai satu baris penuh di bawah CTA utama. Kategori berupa pil horizontal dan menampilkan dua label “Semua”. Hanya satu kolom produk terlihat. Periksa identifier opsi kategori sebelum menyatukan kontrol yang memiliki perilaku setara. Render headless HTML belum menghasilkan screenshot saat audit ini. Perbandingan awal memakai screenshot Xiaomi dan struktur serta CSS wireframe.
