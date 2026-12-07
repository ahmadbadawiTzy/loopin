# MODULE 13 — Advanced Software Engineering & Trade-offs ⚖️🧠

Seorang Junior Developer biasanya berpikir secara **biner**: *"Teknologi A itu bagus, Teknologi B itu jelek. Cara A itu benar, cara B itu salah."*

Tetapi seorang **Principal Software Engineer** atau **Software Architect** berpikir dalam **Trade-offs (Untung-Rugi)**:
> *"There are no solutions, there are only trade-offs."* — Thomas Sowell.

Setiap keputusan arsitektur yang kita ambil selalu ada konsekuensinya:
- Memilih arsitektur super-clean? Kode jadi sangat rapi dan mudah dites, tapi jumlah file bertambah dan butuh waktu setup lebih lama.
- Memilih library pihak ketiga (third-party package)? Fitur cepat selesai hari ini, tapi ada risiko dependensi tersebut ditinggalkan pembuatnya di masa depan (*vendor dependency risk*).
- Menaruh validasi di database RLS? Keamanan sangat tinggi, tapi pengujian lokal butuh setup database emulator yang lebih rumit.

Di modul ini, kita bakal membedah keputusan-keputusan teknis tingkat lanjut (*Advanced Engineering Decisions*) yang diambil di project **Loopin**.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Menjelaskan konsep **Technical Debt** (Hutang Teknis) dan cara mengelolanya secara pragmatis.
2. Memahami strategi **Refactoring** bertahap tanpa merusak sistem yang sedang berjalan.
3. Menganalisis **Trade-offs** di balik pemilihan backend (Supabase vs Firebase vs Custom REST API).
4. Memahami prinsip keamanan tingkat lanjut: **Zero-Trust Client** dan **Principle of Least Privilege**.
5. Mengambil keputusan rekayasa perangkat lunak (*Engineering Decision Making*) berbasis data dan kebutuhan produk.

---

## 2. Studi Kasus Nyata: Migrasi Arsitektur dari Firebase ke Supabase

Keputusan terbesar di codebase Loopin adalah **pembersihan total Firebase dan migrasi 100% ke Supabase**. Mari kita bedah analisis untung-rugi di balik keputusan ini:

| Dimensi | Pendekatan Firebase Lama | Pendekatan Supabase Sekarang | Alasan Engineering & Trade-off |
|---|---|---|---|
| **Model Data** | NoSQL Document-Store (Cloud Firestore) | Relational SQL (PostgreSQL) | **Katalog & E-Commerce butuh Relasi Kuat.** Produk punya relasi ke Kategori, Penjual, Gambar, dan Pesanan. Di Firestore NoSQL, kita harus menduplikat data (denormalisasi), yang rawan inkonsistensi saat profil diupdate. Di PostgreSQL, relasi dijaga via *Foreign Keys* yang kokoh. |
| **Keamanan Data** | Firestore Security Rules (`firestore.rules`) | PostgreSQL Row Level Security (RLS) | **RLS terintegrasi langsung di SQL Engine.** Aturan akses data dieksekusi oleh mesin basis data Postgres, bukan layer proprietary vendor. |
| **Vendor Independence** | Terkunci kuat pada ekosistem Google Cloud. | Berbasis open-source PostgreSQL. | Kita bisa self-host PostgreSQL sendiri di server Docker lokal/VPS kapan saja jika ingin lepas dari cloud berbayar. |
| **Ketergantungan Gradle** | Butuh plugin `com.google.gms.google-services` dan file `google-services.json`. | Murni library Dart/Flutter HTTP & WebSockets. | Build Android Gradle jauh lebih cepat, bebas dari konflik dependensi Google Play Services, dan file APK lebih mudah dikonfigurasi di CI/CD. |

---

## 3. Prinsip Zero-Trust Client: Mengapa HP User Dianggap "Zona Berbahaya"?

Prinsip keamanan nomor satu di mobile engineering:
> **JANGAN PERNAH MEMPERCAYAI INPUT DARI CLIENT/HP PENGGUNA.**

Sebuah APK Android yang dipasang di HP user bisa di-decompile, di-reverse-engineer, di-root, dan request HTTP-nya bisa dicegat (*intercepted*) menggunakan tools seperti *Burp Suite* atau *Charles Proxy*.

### Penerapan Zero-Trust di Loopin:
1. **Pemeriksaan Role Admin di Database:**
   Meskipun hacker berhasil memodifikasi APK Loopin di HP-nya agar tombol "Setujui Produk" muncul, ketika hacker itu mengirim request approve ke Supabase, database akan memeriksa:
   `auth.uid() IN (SELECT id FROM profiles WHERE role = 'admin')`
   Jika akun hacker bukan admin, database PostgreSQL langsung menolak request dengan status `403 Forbidden`.
2. **Aturan Admin Dilarang Berjualan:**
   Aturan bisnis ini diperiksa di dua tempat:
   - Di sisi aplikasi Flutter ([`lib/features/product/data/product_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/product/data/product_repository.dart#L107)): untuk memberikan pesan error instan kepada pengguna tanpa membuang kuota network.
   - Di sisi Database PostgreSQL (RLS / Trigger): sebagai gembok pertahanan terakhir jika request datang dari skrip hacker luar aplikasi.

---

## 4. Mengelola Technical Debt (Hutang Teknis)

Apa itu **Technical Debt**?  
Technical debt adalah jalan pintas yang diambil developer saat menulis kode agar fitur cepat rilis, tetapi membuat pengembangan di masa depan jadi lebih lambat.

Contoh yang pernah terjadi di Loopin:
- Sebelum dibersihkan, di dalam model masih ada method `toFirestore()` dan `typedef FirebaseCatalogRepository`.
- Itu adalah "hutang teknis" masa transisi. Jika dibiarkan bertahun-tahun, programmer baru akan bingung: *"Ini aplikasi pakai Firebase atau Supabase sih?"*
- Melalui sesi audit sebelumnya, kita melunasi hutang teknis tersebut: menghapus method mati (*dead code*), memperbarui unit test, dan membersihkan plugin Gradle yang sudah tidak dipakai.

---

## 5. Practical Exercise & Diskusi Arsitektur

Bayangkan lu adalah Lead Architect di Loopin. Tim marketing meminta fitur baru:
> *"Pengguna ingin bisa menawar harga produk (fitur Nego Harga) langsung di dalam aplikasi sebelum membuat pesanan."*

Sebagai engineer, analisis:
1. Tabel apa yang perlu ditambahkan di database? (Misal: tabel `negotiations`).
2. Apa relasi tabel tersebut dengan `products` dan `profiles`?
3. State apa saja yang dimiliki penawaran? (`pending`, `accepted`, `rejected`, `expired`).
4. Bagaimana aturan RLS-nya agar pengguna lain tidak bisa melihat tawar-menawar orang lain?

---

## 6. Chapter Summary

Di level senior engineering, lu tidak lagi dinilai dari seberapa cepat mengetik kode, melainkan dari **seberapa matang keputusan arsitektur yang lu ambil**:
- Pahami trade-off dari setiap library dan teknologi yang dipilih.
- Terapkan **Zero-Trust Security**: pertahanan sejati selalu berada di backend/database, bukan di tampilan HP.
- Bersihkan **Technical Debt** secara berkala agar codebase tetap gesit berkembang.

Untuk mempermudah lu menghafal istilah-istilah teknis penting, silakan buka kamus istilah di **[MODULE 14 — Engineering Glossary](./14-engineering-glossary.md)**! 🚀
