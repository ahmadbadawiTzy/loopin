# MODULE 06 — Design Patterns 🎨🏗️

Banyak programmer pemula salah paham tentang **Design Patterns**: mereka membaca buku *"Gang of Four (GoF)"*, lalu merasa harus menerapkan semua pattern (Factory, Singleton, Observer, Decorator, Strategy) ke dalam kodenya. Hasilnya? Aplikasi sederhana jadi rumit luar biasa (*overengineering*).

Di dunia software engineering profesional:
> **Design Pattern bukan tujuan, melainkan "resep solusi teruji" untuk mengatasi masalah arsitektur yang berulang kali muncul.**

Jika tidak ada masalah yang butuh resep tersebut, jangan pakai! Di modul ini, kita bakal membedah pattern-pattern yang **benar-benar digunakan di Loopin**, bagaimana cara kerjanya, kapan harus dipakai, dan kapan sebaiknya dihindari.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Memahami dan mengimplementasikan **Repository Pattern**.
2. Memahami **Factory Method Pattern** untuk serialisasi JSON dan instansiasi objek dinamis.
3. Menjelaskan **Singleton Pattern** beserta risiko dan cara aman penggunaannya di Dart.
4. Memahami **Observer Pattern** yang menjadi mesin di balik Riverpod State Management.
5. Memahami **Dependency Injection (DI)** dan Service Locator via Provider.
6. Mengenali tanda-tanda **Overengineering** dan cara menghindarinya.

---

## 2. Bedah Design Pattern Nyata di Loopin

```mermaid
flowchart TD
    subgraph Creational Patterns
        Factory[Factory Method Pattern]
        Singleton[Singleton Pattern]
    end

    subgraph Structural Patterns
        Repo[Repository Pattern]
        Adapter[Adapter Pattern]
    end

    subgraph Behavioral Patterns
        Observer[Observer Pattern via Riverpod]
        Strategy[Strategy Pattern via Auth Provider]
    end

    Factory -->|Instansiasi JSON ke Model| Models[Product, UserProfile, Order]
    Singleton -->|Akses Supabase Client Tunggal| Config[SupabaseConfig]
    Repo -->|Isolasi Database PostgreSQL| DataSources[Supabase SDK]
    Observer -->|Reactivity UI| Screens[ExplorePage, ProfilePage, MyOrdersPage]
```

---

### 1. Repository Pattern (Structural)
Pattern paling penting dalam arsitektur Loopin.

#### Masalah yang Diselesaikan:
Jika UI langsung memanggil SDK database, maka query SQL, format respons JSON, penanganan token kadaluarsa, dan error database akan tercecer di seluruh file widget UI.
#### Implementasi di Loopin:
Buka file [`lib/features/product/data/product_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/product/data/product_repository.dart#L10-L40).
```dart
abstract class ProductRepository {
  Future<void> createProduct(Product product);
  Future<void> updateProduct(Product product);
  Future<void> updateProductStatus(String productId, String status);
  Future<void> deleteProduct(String productId);
  Future<List<Product>> getMyProducts(String sellerId);
}

class SupabaseProductRepository implements ProductRepository { ... }
```
#### Kapan Dipakai?
Gunakan setiap kali aplikasi lu berinteraksi dengan sumber data eksternal (Database, REST API, Local Cache SQLite, Storage).

---

### 2. Factory Pattern (Creational)
Mekanisme pembuatan objek di mana logika instansiasi dibungkus di dalam constructor khusus (`factory`).

#### Implementasi di Loopin:
Buka file [`lib/features/auth/models/user_profile.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/models/user_profile.dart#L100-L125).

```dart
// Dikutip langsung dari lib/features/auth/models/user_profile.dart baris 100-125
  factory UserProfile.fromMap(String id, Map<String, dynamic> data) {
    return UserProfile(
      uid: (data['id'] as String?) ?? id,
      fullName: (data['full_name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      city: (data['city'] as String?) ?? '',
      avatarUrl: data['avatar_url'] as String?,
      role: (data['role'] as String?) ?? AppConstants.roleUser,
      accountStatus:
          (data['account_status'] as String?) ?? AppConstants.statusActive,
      statusReason: data['status_reason'] as String?,
      statusChangedBy: data['status_changed_by'] as String?,
      statusChangedAt: _parseNullableDate(data['status_changed_at']),
      createdAt: _parseDate(data['created_at']),
      updatedAt: _parseDate(data['updated_at'] ?? data['created_at']),
    );
  }
```

#### Keuntungan Teknis:
1. Constructor biasa (`generative constructor`) di Dart tidak bisa memanipulasi data sebelum menginisialisasi field atau mengembalikan objek caching.
2. `factory UserProfile.fromMap` bertindak sebagai penerjemah (*translator*): menerima raw Map dari database, membersihkan tipe data, menangani fallback null, lalu mengembalikan objek `UserProfile` yang aman dan valid.

---

### 3. Singleton Pattern (Creational)
Pola yang menjamin sebuah class **hanya memiliki tepat satu instance** di seluruh siklus hidup aplikasi.

#### Implementasi di Loopin:
Buka file [`lib/core/config/supabase_config.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/config/supabase_config.dart#L5-L16).

```dart
class SupabaseConfig {
  const SupabaseConfig._(); // Private Constructor mencegah instansiasi ganda

  static const String supabaseUrl = 'https://jgstolvsgjriamhffazx.supabase.co';
  static const String supabasePublishableKey = '...';

  /// Client Supabase aktif tunggal
  static SupabaseClient get client => Supabase.instance.client;
}
```

#### Peringatan Penggunaan Singleton:
Jangan jadikan semua class sebagai Singleton! Singleton sulit untuk di-mock saat unit test dan menyimpan state global yang rawan memory leak jika tidak diatur dengan cermat. Di Loopin, Singleton hanya digunakan untuk koneksi client level sistem seperti `SupabaseClient`.

---

### 4. Observer Pattern (Behavioral)
Pola di mana sebuah objek (*Subject/Observable*) memelihara daftar pendengar (*Observers*) dan memberi tahu mereka secara otomatis saat terjadi perubahan status.

Di Loopin, **Riverpod adalah implementasi modern dari Observer Pattern**:
- **Subject**: `authNotifierProvider` atau `buyerOrdersProvider`.
- **Observer**: Widget `MyOrdersPage` atau `ExplorePage`.
- Begitu user menekan tombol "Beli", `buyerOrdersProvider` memberitahu seluruh widget yang mendengarkan melalui `ref.watch()`, sehingga layar langsung refresh otomatis tanpa perlu kita panggil `setState()` manual.

---

### 5. Dependency Injection (DI) via Provider
Pola di mana suatu class tidak menciptakan dependensinya sendiri, melainkan dependensinya "disuntikkan" dari luar.

#### Perbandingan:
- **Tanpa DI (Buruk & Terikat Kuat):**
  ```dart
  class OrderNotifier {
    final repo = SupabaseOrderRepository(); // Kaku, susah dites!
  }
  ```
- **Dengan DI di Loopin (Bersih & Fleksibel):**
  Buka file [`lib/features/order/providers/order_provider.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/providers/order_provider.dart#L10-L20).
  ```dart
  final orderRepositoryProvider = Provider<OrderRepository>((ref) {
    return SupabaseOrderRepository();
  });
  ```
  Di dalam `BuyerOrdersNotifier`:
  ```dart
  final repository = ref.watch(orderRepositoryProvider);
  ```
  Saat kita menjalankan unit test, kita bisa dengan mudah menukar `orderRepositoryProvider` dengan `MockOrderRepository` palsu tanpa menyentuh database nyata!

---

## 3. Cara Menghindari Overengineering

1. **YAGNI (You Aren't Gonna Need It):**  
   Jangan membuat interface abstrak jika class tersebut hanya punya 1 implementasi dan tidak pernah direncanakan untuk di-mock atau diganti.
2. **KISS (Keep It Simple, Stupid):**  
   Jika sebuah masalah bisa selesai dengan fungsi utilitas statis murni (seperti `CurrencyFormatter.formatRupiah`), jangan buat class `CurrencyFormatterFactoryBuilder` yang berbelit-belit.

---

## 4. Practical Exercise

1. Buka file [`lib/features/admin/data/admin_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/data/admin_repository.dart).
2. Temukan method `approveProduct(String productId, String adminId)` dan `rejectProduct(...)`.
3. Analisis bagaimana Repository Pattern membungkus pemanggilan database PostgreSQL dan pencatatan audit log `admin_logs` dalam satu kesatuan aksi.

---

## 5. Chapter Summary

Design Patterns di Loopin diterapkan secara proporsional sesuai kebutuhan:
- **Repository** mengamankan UI dari kerumitan database.
- **Factory** mengamankan parsing data JSON dari crash.
- **Singleton** menjaga efisiensi koneksi jaringan tunggal.
- **Observer (Riverpod)** menghidupkan reaktivitas antarmuka aplikasi.
- **Dependency Injection** memudahkan pengujian kode tanpa internet.

Setelah memahami cetak biru desain ini, mari kita pelajari bagaimana data dimodelkan dan disimpan di database dalam **[MODULE 07 — Data Modeling & Database Engineering](./07-data-modeling-database.md)**! 🚀
