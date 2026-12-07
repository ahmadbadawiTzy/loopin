# MODULE 14 — Engineering Glossary 📖🔍

Kamus istilah teknis software engineering yang sering muncul di dunia kerja profesional, dilengkapi dengan penjelasan santai, analogi, dan kaitannya langsung dengan project **Loopin**.

---

### A
- **Abstract Class:** Class "setengah matang" yang mendefinisikan kontrak method tanpa menuliskan isi kodenya. Contoh di Loopin: [`CatalogRepository`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/data/catalog_repository.dart) mewajibkan ada method `getCategories()`, tapi urusan bagaimana mengambilnya dari database diserahkan ke class konkrit `SupabaseCatalogRepository`.
- **API (Application Programming Interface):** Pintu gerbang resmi bagi aplikasi untuk berbicara dengan server atau sistem lain di internet.
- **Async / Await:** Sintaksis di Dart untuk menjalankan tugas yang butuh waktu (seperti download data) tanpa membekukan layar HP pengguna.
- **AsyncValue:** Tipe data bawaan Riverpod yang membungkus 3 kondisi mutlak saat memuat data: `loading`, `data`, dan `error`.

### B
- **Boilerplate Code:** Potongan kode repetitif yang harus ditulis berulang kali untuk hal sepele.
- **Build / Rebuild:** Proses di mana Flutter menghitung ulang tampilan widget di layar karena ada data (state) yang berubah.

### C
- **Clean Architecture:** Pola arsitektur yang memisahkan aplikasi menjadi lapisan-lapisan konsentris dengan aturan ketergantungan mengarah ke dalam (Domain/Logic tidak boleh tergantung pada Database/UI).
- **Cohesion:** Tingkat fokus suatu class. High Cohesion artinya satu file cuma mengurusi satu hal spesifik (misal: [`CurrencyFormatter`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/currency_formatter.dart)).
- **Composition:** Pola menghubungkan objek dengan konsep *"Has-A"* (Product *memiliki* ProductImage), bukan mewarisi (*Is-A*).
- **Coupling:** Tingkat ketergantungan antar-komponen. Low Coupling artinya perubahan di database tidak akan membuat tombol di UI rusak.

### D
- **Dead Code:** Kode usang di project yang sudah tidak pernah dipanggil lagi oleh fitur mana pun (seperti method `toFirestore()` yang kemarin kita bersihkan).
- **Debounce:** Teknik menunda eksekusi fungsi selama beberapa milidetik sampai user selesai mengetik di form pencarian katalog.
- **Dependency Inversion (DIP):** Prinsip ke-5 SOLID di mana modul tingkat tinggi bergantung pada Interface abstrak, bukan implementasi konkrit.
- **DTO (Data Transfer Object):** Objek data polos yang dipakai khusus untuk mengangkut data lewat jaringan internet.

### E
- **Encapsulation:** Membungkus data internal dan menyembunyikannya dari akses liar luar class via getter/setter.
- **Ephemeral State:** State lokal sementara yang cuma penting buat satu widget kecil (seperti buka-tutup mata password).
- **Event Loop:** Mekanisme internal Dart yang mengatur giliran antrean eksekusi tugas mikro, animasi UI, dan I/O jaringan.

### F
- **Factory Constructor:** Constructor khusus di Dart yang bisa memproses logika parsing, caching, atau validasi sebelum mengembalikan objek jadi (seperti `Product.fromMap`).
- **Foreign Key (FK):** Kolom di tabel database relasional yang mengikat data ke baris di tabel lain (seperti `seller_id` di tabel `products` yang mengarah ke `id` di tabel `profiles`).

### I
- **Immutable Object:** Objek yang nilainya terkunci mati setelah dibuat dan tidak bisa diubah-ubah lagi (semua field bertipe `final`).
- **Interface:** Kontrak kerja yang berisi daftar nama method yang wajib diimplementasikan oleh sebuah class.

### M
- **Mocking:** Membuat objek tiruan (palsu) saat menjalankan unit testing agar pengujian tidak perlu menyalakan internet atau merusak database produksi.

### N
- **Null Safety:** Fitur bahasa Dart yang menjamin sebuah variabel tidak mungkin bernilai `null` kecuali secara eksplisit diizinkan dengan tanda `?`.

### O
- **Observer Pattern:** Pola desain di mana widget otomatis mendengarkan dan mengupdate dirinya sendiri saat state di Riverpod berubah.

### P
- **Polymorphism:** Kemampuan banyak objek berbeda bentuk untuk diperlakukan sebagai satu tipe induk yang sama (seperti turunan `AppException`).
- **ProviderScope:** Widget akar pembungkus di `main.dart` yang bertindak sebagai "brankas" penyimpan seluruh state Riverpod di memori RAM.

### R
- **Race Condition:** Bug berbahaya di mana dua operasi asinkron balapan dan hasilnya tidak terduga karena urutan selesainya terbalik.
- **Refactoring:** Mengubah dan merapikan struktur internal kode tanpa mengubah perilaku fitur di mata pengguna.
- **Repository Pattern:** Jembatan isolasi antara layer logika aplikasi dengan sumber data mentah (Supabase/Database).
- **Row Level Security (RLS):** Fitur keamanan di PostgreSQL yang memeriksa hak akses setiap baris data langsung di dalam mesin database.

### S
- **Sealed Class:** Class induk yang dibatasi sehingga hanya bisa di-extend di dalam satu file yang sama, memungkinkan pengecekan `switch` komprehensif tanpa cabang default yang terlewat.
- **Serialization:** Mengubah objek di memori menjadi format teks/JSON agar bisa dikirim lewat jaringan internet (`toMap`).
- **Single Source of Truth (SSOT):** Prinsip di mana satu data hanya boleh memiliki satu tempat penyimpanan resmi di seluruh aplikasi.
- **Singleton:** Class yang hanya diizinkan memiliki tepat 1 instansiasi di seluruh siklus hidup aplikasi (seperti `SupabaseConfig`).

### T
- **Technical Debt:** Hutang teknis akibat jalan pintas saat menulis kode yang membuat pengembangan di masa depan menjadi lambat dan rapuh.
- **Type Promotion:** Kemampuan compiler Dart untuk secara otomatis mengubah tipe data variabel yang lebih spesifik setelah dilakukan pengecekan `if (x is String)`.

### Z
- **Zero-Trust Client:** Paradigma keamanan modern yang mengasumsikan bahwa perangkat HP pengguna adalah lingkungan yang tidak aman dan bisa dimanipulasi oleh hacker.
