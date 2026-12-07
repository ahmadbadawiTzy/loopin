# MODULE 01 — Programming Fundamentals 🧱

Sebelum kita ngomongin arsitektur microservices, clean architecture, atau state management canggih, ada satu hal mutlak yang kudu lu kuasai: **fondasi bahasa dan mekanika eksekusi kode**.

Banyak developer pemula bikin aplikasi yang lambat, boros memori (*memory leak*), atau sering crash mendadak (*Null Pointer Exception* / Red Screen of Death) bukan karena arsitekturnya jelek, tapi karena nggak paham hal-hal dasar: kapan variabel dialokasikan di memori, beda `final` vs `const`, dan bagaimana Dart memperlakukan tipe data serta null safety.

Di modul ini, kita bakal membedah bagaimana konsep-konsep fundamental pemrograman diimplementasikan secara elegan di project **Loopin**.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Menjelaskan perbedaan mendasar antara `var`, `final`, `const`, dan `late` di Dart beserta alokasi memorinya.
2. Memahami sistem tipe data (*Static Typing & Type Inference*) di Dart.
3. Menulis fungsi dan method yang bersih dengan parameter posisi (*positional*), opsional (*optional*), dan bernama (*named parameters*).
4. Menerapkan kontrol alur percabangan (*conditional*) dan perulangan (*looping/collection methods*) yang efisien.
5. Memahami sistem penanganan `null` (*Sound Null Safety*) untuk mencegah runtime crash.

---

## 2. Conceptual Foundation & Real-World Analogy

### Analogi Nyata: Kotak Brankas, Stiker Segel, dan Wadah Plastik
- **Variabel biasa (`var`)**: Seperti wadah plastik bertuliskan spidol. Hari ini lu isi buku, besok lu buang isinya dan ganti sepatu, wadahnya tetap sama tapi isinya bisa gonta-ganti kapan aja saat aplikasi jalan.
- **`final`**: Seperti kotak kado yang lu bungkus dan rekatkan dengan lakban sekali jalan saat acara ulang tahun dimulai (*runtime*). Isinya baru lu tentukan saat acara berjalan (misal dapat input jam berapa sekarang atau input dari server), tapi setelah dimasukkan, lu nggak bisa ganti lagi isinya seumur hidup.
- **`const`**: Seperti cetakan kue dari pabrik sebelum hari ulang tahun tiba (*compile-time*). Dari semenjak aplikasi belum dicompile jadi APK, bentuk dan isinya udah pasti dan nggak bakal pernah berubah selamanya. Komputer cukup bikin cetakan ini satu kali di memori dan membagikannya ke mana-mana secara hemat.

---

## 3. Technical Explanation: Mengapa Ini Penting di Flutter/Dart?

Dart adalah bahasa yang memiliki fitur **Sound Null Safety**. Artinya: secara default, sebuah variabel **TIDAK BISA BERNILAI NULL** kecuali lu secara eksplisit menambahkan tanda tanya `?` di belakang tipe datanya (misal: `String?`).

Keuntungannya apa? Compiler Dart bisa mendeteksi 100% potensi error "data kosong" sebelum kode lu dijalankan di HP user. Lu nggak bakal nemuin drama klasik `NullPointerException` atau `Uncaught TypeError: Cannot read properties of undefined` yang sering bikin frustrasi di JavaScript jadul.

---

## 4. Loopin Implementation & Code Walkthrough

Mari kita bedah langsung implementasi di codebase Loopin.

### Studi Kasus 1: `const` vs `final` vs `static` pada Konstanta Aplikasi
Buka file [`lib/core/constants/app_constants.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/constants/app_constants.dart#L15-L35).

```dart
// Dikutip langsung dari lib/core/constants/app_constants.dart baris 15-35
class AppConstants {
  const AppConstants._();

  // Batasan Input Teks
  static const int minFullNameLength = 3;
  static const int maxFullNameLength = 50;
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 64;

  static const int minProductTitleLength = 5;
  static const int maxProductTitleLength = 80;
  static const int minProductDescLength = 20;
  static const int maxProductDescLength = 1000;

  // Batasan Harga
  static const int minProductPrice = 1000;
  static const int maxProductPrice = 100000000; // 100 Juta Rupiah

  // Batasan Gambar
  static const int maxProductImages = 5;
  static const int maxImageFileSize = 5 * 1024 * 1024; // 5 MB (Storage rule)
```

#### Code Walkthrough:
1. **`const AppConstants._();`**: Ini adalah *Private Named Constructor*. Karena semua nilainya statis, class ini nggak boleh bisa diinstansiasi menjadi objek (`new AppConstants()` dilarang).
2. **`static const int minFullNameLength = 3;`**:
   - `static`: Nilai ini milik class `AppConstants`, bukan milik objek instansiasi. Diakses langsung dengan `AppConstants.minFullNameLength`.
   - `const`: Nilai dialokasikan satu kali di memori saat kompilasi. Jika dipanggil di 100 form berbeda, memorinya tetap memakai 1 alamat memori yang sama.
   - `int`: Tipe data integer murni 64-bit.

---

### Studi Kasus 2: Null Safety & Collection Manipulation di Helper
Buka file [`lib/core/utils/keyword_generator.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/keyword_generator.dart#L5-L20).

```dart
// Dikutip langsung dari lib/core/utils/keyword_generator.dart baris 5-20
  static List<String> generateKeywords(String title) {
    if (title.trim().isEmpty) return const [];

    // Bersihkan karakter khusus dan ubah ke huruf kecil
    final cleaned = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');

    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((token) => token.length >= 2)
        .toSet()
        .toList();

    return tokens;
  }
```

#### Code Walkthrough:
1. **`String title`**: Perhatikan tidak ada tanda tanya `?`. Ini artinya parameter `title` **dijamin tidak mungkin `null`**. Jika ada pemanggil yang iseng mengirim `null`, Dart analyzer langsung menolak saat kompilasi.
2. **`return const [];`**: Alih-alih membuat list kosong baru di memori (`return [];`), Loopin mengembalikan objek list konstanta kosong yang sudah ada di memori. Ini adalah optimasi mikro performa yang sangat disukai garbage collector Flutter.
3. **Chaining Collection Methods (`.split().where().toSet().toList()`)**:
   - `.split()`: Memecah String menjadi `List<String>`.
   - `.where(...)`: Mengfilter elemen (hanya kata dengan panjang $\ge 2$ karakter).
   - `.toSet()`: Struktur data **Set** otomatis membuang kata duplikat (karena Set hanya menyimpan elemen unik).
   - `.toList()`: Mengubah kembali Set menjadi List terurut.

---

### Studi Kasus 3: Nullable Data Handling & Defensive Parsing
Buka file [`lib/features/catalog/models/product.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/models/product.dart#L167-L181).

```dart
// Dikutip langsung dari lib/features/catalog/models/product.dart baris 167-181
  static DateTime _parseDate(Object? val, [DateTime? defaultVal]) {
    if (val is DateTime) return val;
    if (val is String) {
      final parsed = DateTime.tryParse(val);
      if (parsed != null) return parsed;
    }
    return defaultVal ?? DateTime.now();
  }

  static DateTime? _parseNullableDate(Object? val) {
    if (val == null) return null;
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    return null;
  }
```

#### Code Walkthrough:
1. **`Object? val`**: Menerima input apa saja dari JSON database dan mengizinkan nilai `null`.
2. **`[DateTime? defaultVal]`**: Parameter kedua berada di dalam kurung siku `[...]`, yang artinya **Optional Positional Parameter**. Pemanggil boleh mengisinya atau tidak.
3. **Type Promotion (`if (val is String)`)**: Begitu dicek dengan `is String`, Dart secara cerdas mengubah (*type promote*) tipe `val` di dalam blok tersebut dari `Object?` menjadi `String`, sehingga method `DateTime.tryParse(val)` valid dipanggil.
4. **Null-Coalescing Operator (`defaultVal ?? DateTime.now()`)**: Jika `defaultVal` tidak null, gunakan `defaultVal`. Tapi jika `defaultVal` ternyata null, gunakan fallback `DateTime.now()`.

---

## 5. Common Mistakes yang Sering Dilakukan Pemula

1. **Memakai `var` untuk segala hal tanpa tipe yang jelas:**
   - *Buruk:* `var x = getData();` (sulit dibaca saat kode membesar).
   - *Benar:* `final List<Product> products = await repository.fetchProducts();`
2. **Menggunakan tanda seru `!` (Bang Operator) sembarangan:**
   - *Bahaya:* `user.profile!.city!.toUpperCase()`
   - Jika `profile` atau `city` ternyata bernilai null di database, aplikasi bakal langsung crash seketika!
   - *Solusi:* Gunakan safe call `user.profile?.city?.toUpperCase() ?? 'KOTA BELUM DIATUR'`.
3. **Membuat list baru di perulangan tanpa memanfaatkan method fungsional:**
   - Alih-alih membuat loop manual dengan `for (var i = 0; i < n; i++)`, di Dart gunakan method `map()`, `where()`, `expand()`, atau `fold()`.

---

## 6. Practical Exercise (Latihan Praktik Mandiri)

1. Buka file [`lib/core/utils/validators.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/validators.dart).
2. Temukan method `validatePrice(String? value)`.
3. Analisis bagaimana parameter nullable `String?` ditangani pertama kali sebelum diconvert menjadi integer menggunakan `int.tryParse()`.
4. Coba tuliskan di secarik kertas: apa yang terjadi jika user menginput string `"abc"`, `null`, `"-500"`, atau `"150000"`? Cocokkan dengan unit test di [`test/unit/validators_test.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/test/unit/validators_test.dart#L45-L65).

---

## 7. Chapter Summary

Fondasi bahasa bukan sekadar aturan sintaksis kaku, melainkan alat bagi seorang engineer untuk mengontrol efisiensi memori dan keandalan sistem. Di Loopin:
- Konstanta dioptimasi di waktu kompilasi menggunakan `static const`.
- Null safety diterapkan secara disiplin tanpa pemanggilan operator `!` yang ceroboh.
- Manipulasi data teks dan koleksi dilakukan secara fungsional menggunakan method bawaan Dart yang hemat memori.

Setelah memahami mekanika dasar ini, mari kita naik ke tingkat abstraksi berikutnya di **[MODULE 02 — Object-Oriented Programming](./02-object-oriented-programming.md)**! 🚀
