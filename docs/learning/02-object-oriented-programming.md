# MODULE 02 — Object-Oriented Programming (OOP) 🏛️

Object-Oriented Programming (OOP) bukan sekadar materi hafalan untuk lulus ujian kampus (Class, Object, Inheritance, Polymorphism). Di industri software engineering nyata, OOP adalah **cara kita memodelkan dunia nyata ke dalam struktur kode yang masuk akal, teratur, dan mudah dipelihara**.

Di marketplace **Loopin**, kita berurusan dengan baju bekas (produk), penjual, pembeli, pesanan, dan laporan pengaduan. Tanpa OOP, semua data ini bakal tercecer sebagai `Map<String, dynamic>` yang rentan typo dan bikin pusing tujuh keliling.

Di modul ini, kita bakal membedah bagaimana 4 pilar OOP serta prinsip komposisi (*Composition over Inheritance*) benar-benar bekerja di dalam codebase Loopin.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Menjelaskan perbedaan antara Class (cetak biru) dan Object (wujud nyata di memori).
2. Memahami peran Constructor (generative, named, factory, private, dan const constructors).
3. Menerapkan Enkapsulasi (*Encapsulation*) dan getter untuk menyembunyikan detail logika internal.
4. Menganalisis Polimorfisme (*Polymorphism*) dan Abstraksi (*Abstraction*) melalui Abstract Class dan Sealed Class.
5. Memahami mengapa prinsip **Composition over Inheritance** lebih diutamakan dalam arsitektur modern.

---

## 2. Conceptual Foundation & Analogi Sederhana

```mermaid
classDiagram
    class Product {
        +String id
        +String title
        +int price
        +String status
        +List~ProductImage~ images
        +bool isAvailable
        +bool isSold
        +toMap() Map
    }
    class ProductImage {
        +String storagePath
        +String downloadUrl
        +int sortOrder
        +toMap() Map
    }
    Product "1" *-- "many" ProductImage : Composition (Memiliki)
```

### Analogi KTP & Manusia
- **Class**: Format blanko KTP kosong dari Dukcapil. Di situ ada kolom: Nama, NIK, Tempat/Tgl Lahir, Alamat. Blanko ini belum mewakili siapa-siapa.
- **Object**: KTP milik lu pribadi (Nama: Budi, NIK: 3201xxx). Datanya riil tersimpan secara fisik di dompet (alokasi di memori RAM).
- **Encapsulation**: Orang lain boleh tahu nama lu dari KTP, tapi orang lain nggak bisa langsung mengubah isi otak atau sidik jari lu secara sembarangan tanpa seizin lu.
- **Composition**: Tubuh manusia bukan "turunan" (*inheritance*) dari Jantung atau Paru-paru. Manusia *memiliki* Jantung dan Paru-paru (*composition*).

---

## 3. Penerapan OOP Nyata di Codebase Loopin

Mari kita bedah langsung implementasi di kode Loopin.

### A. Class, Immutability, dan Factory Constructor
Buka file [`lib/features/catalog/models/product.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/models/product.dart#L33-L75).

```dart
// Dikutip langsung dari lib/features/catalog/models/product.dart baris 33-75
class Product {
  final String id;
  final String sellerId;
  final String sellerName;
  final String? sellerCity;
  final String categoryId;
  final String categoryName;
  final String title;
  final List<String> searchKeywords;
  final String description;
  final int price;
  final String size;
  final String? sizeNote;
  final String condition;
  final String? conditionNote;
  final String status;
  final String moderationStatus;
  final String? moderationReason;
  final String? moderatedBy;
  final DateTime? moderatedAt;
  final DateTime? soldAt;
  final List<ProductImage> images;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.sellerId,
    this.sellerName = '',
    this.sellerCity,
    required this.categoryId,
    this.categoryName = '',
    required this.title,
    this.searchKeywords = const [],
    required this.description,
    required this.price,
    required this.size,
    this.sizeNote,
    required this.condition,
    this.conditionNote,
    this.status = AppConstants.statusAvailable,
    this.moderationStatus = AppConstants.modPending,
    this.moderationReason,
    this.moderatedBy,
    this.moderatedAt,
    this.soldAt,
    this.images = const [],
    required this.createdAt,
    required this.updatedAt,
  });
```

#### Code Walkthrough:
1. **Immutable Class (`final` properties)**: Semua field bertipe `final`. Begitu objek `Product` diciptakan, propertinya tidak bisa diubah langsung (`product.price = 50000;` akan error). Jika ingin mengubah data, kita membuat objek baru hasil modifikasi lewat method `copyWith()`. Ini mencegah bug perubahan data liar di memori (*side-effects*).
2. **`const Product(...)`**: Objek dapat dibuat sebagai konstanta jika seluruh argumennya konstan, menghemat siklus pembersihan sampah (*Garbage Collection*).
3. **Default Parameter Values (`this.status = AppConstants.statusAvailable`)**: Memberikan nilai awal yang aman sesuai *business logic* jika pemanggil tidak menyediakannya.

---

### B. Encapsulation & Derived Properties (Getters)
Buka file [`lib/features/catalog/models/product.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/models/product.dart#L77-L95).

```dart
// Dikutip langsung dari lib/features/catalog/models/product.dart baris 77-95
  bool get isApproved => moderationStatus == AppConstants.modApproved;
  bool get isPending => moderationStatus == AppConstants.modPending;
  bool get isRejected => moderationStatus == AppConstants.modRejected;

  bool get isAvailable =>
      status == AppConstants.statusAvailable && isApproved;

  bool get isSold => status == AppConstants.statusSold;
  bool get isArchived => status == AppConstants.statusArchived;

  String? get primaryImageUrl =>
      images.isNotEmpty ? images.first.downloadUrl : null;
```

#### Engineering Analysis:
Mengapa kita membuat getter `isAvailable` daripada membiarkan UI mengecek manual?
- **Tanpa Getter (Buruk):** Di halaman Beranda, Jelajah, dan Detail Produk, programmer UI harus mengetik:
  `if (product.status == 'available' && product.moderationStatus == 'approved')`
  Jika suatu hari aturan bisnis berubah (misal: "harus dicek juga apakah seller-nya tidak diblokir"), kita harus mencari dan mengubah puluhan file UI!
- **Dengan Getter (Enkapsulasi):** UI cukup membaca `if (product.isAvailable)`. Logika internal aman terbungkus di dalam class model. UI tidak perlu tahu detail rumit di baliknya.

---

### C. Abstraksi & Polimorfisme: Sealed Class Hierarki Error
Buka file [`lib/core/errors/app_exception.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/errors/app_exception.dart#L3-L35).

```dart
// Dikutip langsung dari lib/core/errors/app_exception.dart baris 3-35
sealed class AppException implements Exception {
  final String message;
  final String? code;

  const AppException(this.message, [this.code]);

  @override
  String toString() => message;
}

/// Kesalahan autentikasi: login gagal, token kadaluarsa, email sudah terdaftar
class AuthException extends AppException {
  const AuthException(super.message, [super.code]);
}

/// Kesalahan hak akses: user mencoba aksi admin, atau mengakses data user lain
class PermissionException extends AppException {
  const PermissionException(super.message, [super.code]);
}

/// Kesalahan validasi input pengguna
class ValidationException extends AppException {
  const ValidationException(super.message, [super.code]);
}

/// Kesalahan koneksi jaringan atau timeout
class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Koneksi internet bermasalah. Periksa jaringan Anda.',
    super.code,
  ]);
}
```

#### Code Walkthrough:
1. **`sealed class AppException`**: Kata kunci `sealed` (diperkenalkan di Dart 3) adalah bentuk abstraksi modern. Class ini **tidak bisa di-extend di luar file ini**.
2. **Polymorphism & Pattern Matching**: Di layer UI atau Provider, kita bisa menangani berbagai jenis exception menggunakan konstruksi `switch` ekspresi:
   ```dart
   final errorMessage = switch (exception) {
     AuthException e => 'Autentikasi gagal: ${e.message}',
     NetworkException _ => 'Periksa koneksi WiFi/kuota Anda',
     PermissionException _ => 'Anda tidak memiliki hak akses admin',
     _ => 'Terjadi kesalahan sistem',
   };
   ```
   Dart compiler akan **menjamin kelengkapan (*exhaustiveness checking*)** bahwa seluruh turunan `AppException` telah ditangani tanpa ada skenario yang terlewat.

---

### D. Komposisi (*Composition*) vs Warisan (*Inheritance*)
Lihat kembali model `Product` dan `ProductImage`:
- `Product` tidak mewarisi (*inherit*) `ProductImage`.
- Sebaliknya, `Product` tersusun atas daftar `List<ProductImage> images`.
Ini adalah contoh nyata **Composition**. Objek `Product` memiliki hubungan *"Has-A"* (Product memiliki beberapa Image), bukan *"Is-A"* (Product adalah sebuah Image). Hubungan komposisi jauh lebih fleksibel karena perubahan struktur gambar tidak akan merusak kontrak produk.

---

## 4. Common Mistakes

1. **Membuat class model yang *mutable* (menggunakan `var` di properties model):**
   Membuat properti bisa diubah dari mana saja (`product.title = "Baru"`) membuat alur data sulit dilacak (*hard to debug*). Selalu gunakan `final`.
2. **Menaruh logika bisnis berat di dalam Model:**
   Model bertugas menyimpan data dan aturan derivasi sederhana (seperti getter status). Jangan menaruh panggilan API database (seperti `product.saveToSupabase()`) di dalam Model. Simpan operasi I/O di **Repository**.

---

## 5. Practical Exercise

1. Buka file [`lib/features/order/models/order.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/models/order.dart).
2. Temukan baris getter `canBeConfirmedBySeller` dan `canBeCancelled`.
3. Analisis kondisi apa saja yang harus dipenuhi agar sebuah pesanan bisa dibatalkan oleh pembeli.
4. Perhatikan bagaimana method `copyWith(...)` dirancang untuk mengembalikan instance baru dengan modifikasi sebagian nilai field.

---

## 6. Chapter Summary

OOP di level profesional bukan sekadar membungkus variabel ke dalam fungsi. Di Loopin:
- **Immutability** melindungi integritas data dari side-effects liar.
- **Encapsulation** lewat getter menyederhanakan kode tampilan dan menyatukan aturan bisnis.
- **Sealed Class & Abstraction** menghadirkan penanganan error yang terstruktur, aman, dan mudah dilacak.

Setelah memahami bagaimana data dibungkus dalam objek, sekarang saatnya kita melihat gambaran besar bagaimana objek-objek ini ditata dalam sistem melalui **[MODULE 03 — Application Architecture](./03-application-architecture.md)**! 🚀
