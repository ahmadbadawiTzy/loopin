# MODULE 05 — SOLID Principles 💎

Kalau ada satu topik yang membedakan antara *"tukang ketik kode yang asal jadi"* dengan *"Software Engineer profesional"*, topik itu adalah **SOLID Principles**.

SOLID adalah akronim dari 5 prinsip desain berorientasi objek yang dipopulerkan oleh **Robert C. Martin (Uncle Bob)**. Tujuannya sederhana:
> **Membuat perangkat lunak mudah dipahami, mudah dikembangkan, fleksibel terhadap perubahan, dan tidak gampang rusak saat ada fitur baru.**

Di modul ini, kita nggak cuma bakal membahas teori normatif SOLID. Kita bakal mengaudit langsung bagaimana **kelima prinsip SOLID diterapkan di dalam codebase Loopin**, apa manfaat nyatanya, dan di mana saja batas penerapannya agar tidak jatuh ke jurang *overengineering*.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Menjelaskan dan menganalisis **Single Responsibility Principle (SRP)**.
2. Memahami **Open/Closed Principle (OCP)** dalam penambahan fitur baru tanpa merusak kode lama.
3. Menerapkan **Liskov Substitution Principle (LSP)** pada struktur pewarisan objek.
4. Menerapkan **Interface Segregation Principle (ISP)** agar interface tidak terlalu gemuk (*fat interface*).
5. Menerapkan **Dependency Inversion Principle (DIP)** untuk membalik arah ketergantungan modul tingkat tinggi.

---

## 2. Bedah Kelima Prinsip SOLID di Codebase Loopin

```mermaid
flowchart LR
    SRP[S - Single Responsibility]
    OCP[O - Open/Closed]
    LSP[L - Liskov Substitution]
    ISP[I - Interface Segregation]
    DIP[D - Dependency Inversion]

    SRP -->|Satu Alasan Berubah| ModulFokus[Modul Fokus & Rapi]
    OCP -->|Extensible via Polymorphism| AmanPerubahan[Aman Dikembangkan]
    LSP -->|Subtype Dapat Menggantikan Base| HierarkiSehat[Hierarki Objek Sehat]
    ISP -->|Interface Ringkas & Spesifik| KontrakJelas[Kontrak Client Jelas]
    DIP -->|Tergantung Abstraksi, Bukan Detail| LowCoupling[Bebas Vendor Lock-in]
```

---

### 1. Single Responsibility Principle (SRP)
> *"A class should have one, and only one, reason to change."*  
> (Sebuah class hanya boleh punya satu tanggung jawab dan satu alasan untuk berubah).

#### Masalah yang Diselesaikan:
Bayangkan kalau fungsi validasi email, kalkulasi diskon harga, pemotongan ukuran gambar, dan query database semuanya dimasukkan ke dalam class `ProductPage`. Setiap kali ada perubahan desain form atau aturan diskon, file `ProductPage` harus diedit. File jadi ribuan baris dan risiko merusak hal lain sangat tinggi.

#### Bukti Implementasi di Loopin:
Buka file [`lib/core/utils/currency_formatter.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/currency_formatter.dart#L3-L20) dan [`lib/core/utils/validators.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/validators.dart#L5-L25).

```dart
// Dikutip langsung dari lib/core/utils/currency_formatter.dart baris 3-15
class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static String formatRupiah(int amount) {
    return _formatter.format(amount);
  }
}
```

#### Analisis Engineering:
Class `CurrencyFormatter` hanya punya **SATU ALASAN UNTUK BERUBAH**: yaitu jika format mata uang Rupiah di Indonesia berubah (misal aturan pemisah titik/koma). Ia tidak peduli apakah angka itu harga baju, ongkos kirim, atau saldo dompet.
Begitu juga dengan `Validators`: ia hanya bertanggung jawab memvalidasi string regex input form, bukan mengurus tampilan widget atau panggilan database.

---

### 2. Open/Closed Principle (OCP)
> *"Software entities should be open for extension, but closed for modification."*  
> (Software harus terbuka untuk dikembangkan, tetapi tertutup untuk modifikasi langsung pada kode yang sudah stabil).

#### Masalah yang Diselesaikan:
Jika ada jenis error baru atau status moderasi baru, kita tidak boleh mengacak-acak class induk yang sudah teruji stabil.

#### Bukti Implementasi di Loopin:
Buka file [`lib/core/errors/app_exception.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/errors/app_exception.dart#L3-L35).

```dart
// Dikutip langsung dari lib/core/errors/app_exception.dart
sealed class AppException implements Exception {
  final String message;
  final String? code;
  const AppException(this.message, [this.code]);
}

class AuthException extends AppException { ... }
class PermissionException extends AppException { ... }
class ValidationException extends AppException { ... }
class NetworkException extends AppException { ... }
```

#### Analisis Engineering:
Jika besok Loopin menambahkan fitur pembayaran payment gateway (Midtrans / Xendit), kita tidak perlu mengubah kode inti `AppException`. Kita cukup **meng-extend** error baru:
```dart
class PaymentGatewayException extends AppException {
  const PaymentGatewayException(super.message, [super.code]);
}
```
Class dasar `AppException` tetap tertutup dari modifikasi, tetapi sistem terbuka untuk jenis error baru.

---

### 3. Liskov Substitution Principle (LSP)
> *"Subtypes must be substitutable for their base types without altering the correctness of the program."*  
> (Class turunan harus bisa menggantikan posisi class induknya tanpa merusak kebenaran program).

#### Bukti Implementasi di Loopin:
Semua turunan `AppException` (seperti `ValidationException` atau `NetworkException`) mengimplementasikan kontrak `toString()` dan properti `message` dari `Exception`.
Di layer provider atau UI:
```dart
void showError(AppException e) {
  showSnackBar(e.message);
}
```
Fungsi `showError` menerima `AppException`. Apakah kita mengoper `AuthException`, `ValidationException`, atau `PermissionException`, fungsi tersebut tetap berjalan dengan benar 100% tanpa crash atau kelakuan aneh.

---

### 4. Interface Segregation Principle (ISP)
> *"Clients should not be forced to depend upon interfaces that they do not use."*  
> (Client tidak boleh dipaksa bergantung pada interface atau kontrak fungsi yang tidak mereka butuhkan).

#### Bukti Implementasi di Loopin:
Bandingkan antara [`AuthRepository`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/data/auth_repository.dart) dan [`ProfileRepository`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/profile/data/profile_repository.dart).

Di Loopin, fitur login/register dipisahkan dari fitur update avatar & domisili profil:
- `AuthRepository`: Bertanggung jawab atas autentikasi kredensial pengguna (email, password, Google OAuth session).
- `ProfileRepository`: Bertanggung jawab atas data profil pengguna (update nama, kota, nomor WA penjual).

Bayangkan jika semuanya digabung ke dalam satu interface raksasa `UserRepository` (ada login, logout, resetPassword, uploadAvatar, updateCity, blockUser, approveProduct). Widget di halaman edit profil akan dipaksa mengenal method `signInWithGoogle` yang sama sekali tidak ada kaitannya dengan form edit profil!

---

### 5. Dependency Inversion Principle (DIP)
> *"High-level modules should not depend on low-level modules. Both should depend on abstractions."*  
> (Modul tingkat tinggi tidak boleh bergantung pada modul tingkat rendah. Keduanya harus bergantung pada abstraksi).

Ini adalah prinsip paling sakti yang baru saja kita buktikan di migrasi Loopin dari Firebase ke Supabase.

#### Bukti Implementasi di Loopin:
Buka file [`lib/features/catalog/data/catalog_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/data/catalog_repository.dart#L10-L35).

```dart
// Dikutip langsung dari lib/features/catalog/data/catalog_repository.dart baris 10-35
abstract class CatalogRepository {
  Future<List<Category>> getCategories();
  Future<List<Product>> getExploreProducts({
    String? categoryId,
    String? searchQuery,
    int? minPrice,
    int? maxPrice,
    String? size,
    String? condition,
    int limit = 20,
    int offset = 0,
  });
  Future<Product?> getProductById(String id);
}

class SupabaseCatalogRepository implements CatalogRepository {
  final SupabaseClient _supabase;
  // ... implementasi detail database Supabase ...
}
```

Dan di provider [`lib/features/catalog/providers/catalog_provider.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/providers/catalog_provider.dart#L10-L15):

```dart
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return SupabaseCatalogRepository();
});
```

#### Analisis Engineering:
Perhatikan bahwa `catalogRepositoryProvider` bertipe `Provider<CatalogRepository>` (mengarah ke **Interface Abstraksi**, bukan class konkrit `SupabaseCatalogRepository`).
- Modul tingkat tinggi (`CatalogNotifier`) hanya bergantung pada kontrak `CatalogRepository`.
- Ketika sebelumnya Loopin bermigrasi dari Firebase ke Supabase, **CatalogNotifier dan Halaman UI ExplorePage tidak perlu diubah sama sekali!** Kita cukup mengganti implementasi di balik abstraksi tersebut.
- Hal ini juga membuat unit testing sangat mudah: kita bisa membuat `MockCatalogRepository` untuk pengujian tanpa perlu koneksi internet!

---

## 3. Evaluasi Kualitas & Trade-offs di Loopin

| Prinsip | Status di Loopin | Evaluasi Pragmatis & Catatan |
|---|---|---|
| **SRP** | ✅ Sangat Baik | Utilitas, model, formatter, dan validator terisolasi rapi. |
| **OCP** | ✅ Baik | Hierarki Exception dan Model menggunakan sealed/extensible classes. |
| **LSP** | ✅ Sangat Baik | Tidak ada method anak yang melempar `UnimplementedError` pada turunan interface. |
| **ISP** | ✅ Baik | Repository dipisah per domain fitur (`order`, `product`, `auth`, `profile`). |
| **DIP** | ✅ Sangat Baik | Seluruh fitur menggunakan repository interface abstrak dan diinjeksikan via Riverpod Provider. |

---

## 4. Chapter Summary

SOLID bukan sekadar jargon untuk terlihat pintar saat interview. SOLID adalah **pedoman bertahan hidup sebuah codebase**:
- **SRP** menjaga file tetap kecil dan fokus.
- **OCP** memungkinkan penambahan fitur tanpa merusak fitur lama.
- **LSP** menjaga konsistensi perilaku objek.
- **ISP** mencegah kontrak fungsi yang membengkak.
- **DIP** membebaskan aplikasi dari keterikatan kaku terhadap satu vendor database/backend tertentu.

Setelah memahami prinsip-prinsip ini, mari kita pelajari cetak biru solusi masalah yang berulang di **[MODULE 06 — Design Patterns](./06-design-patterns.md)**! 🚀
