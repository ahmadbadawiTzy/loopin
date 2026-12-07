# MODULE 03 — Application Architecture 🏛️📐

Di dunia software engineering, sering ada perdebatan: *"Aplikasi gue jalan kok walau semua kodenya ditaruh di satu file `main.dart` 3000 baris, kenapa harus ribet bikin arsitektur berlapis?"*

Jawabannya sederhana: **Aplikasi yang tidak punya arsitektur yang baik adalah bom waktu.**
Ketika aplikasi masih kecil, semua terasa gampang. Tapi begitu fitur bertambah (ada login, upload foto, moderasi admin, filter kategori, checkout pesanan), kode yang campur aduk bakal jadi mimpi buruk:
- Mau benerin bug di halaman profil, malah halaman checkout yang rusak.
- Mau ganti backend dari Firebase ke Supabase, harus bongkar ratusan file tampilan (UI).
- Programmer baru butuh waktu 3 bulan cuma buat paham alur kodenya.

Di modul ini, kita bakal membedah bagaimana arsitektur nyata di **Loopin** dirancang dengan pendekatan **Layered Architecture & Clean Architecture Principles**.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Menjelaskan konsep **Separation of Concerns (SoC)** dalam rekayasa perangkat lunak.
2. Membedah 4 layer utama aplikasi: **Presentation Layer**, **Application/Domain Logic Layer**, **Data Layer**, dan **Core Layer**.
3. Menjelaskan prinsip **Dependency Rule** (arah ketergantungan yang benar).
4. Memahami konsep **Coupling** (keterikatan antar-komponen) dan **Cohesion** (fokus tanggung jawab modul).
5. Mengidentifikasi struktur arsitektur nyata pada direktori project Loopin.

---

## 2. Conceptual Foundation & Analogi Sederhana

```mermaid
flowchart TD
    subgraph Presentation Layer [Layer UI / Tampilan]
        UI[Screens / Widgets]
    end

    subgraph Logic / State Layer [Layer Logika & State]
        Notifier[Riverpod Notifiers]
    end

    subgraph Data Layer [Layer Akses Data]
        Repo[Repositories & Data Sources]
        Models[Domain Models / Entities]
    end

    subgraph Infrastructure [Backend & Eksternal]
        Supabase[(Supabase Cloud Database & Storage)]
        GoogleAuth[Google Play Services OAuth]
    end

    UI -->|1. User Interaction / ref.watch| Notifier
    Notifier -->|2. Request Data / Mutasi| Repo
    Repo -->|3. Read / Write Data| Supabase
    Repo -->|4. Parse JSON to Model| Models
    Models -->|5. Typed Data Stream| Notifier
    Notifier -->|6. Rebuild Reactive Widget| UI
```

### Analogi Restoran Cepat Saji
Bayangkan sebuah restoran burger profesional:
1. **Pelayan / Kasir (Presentation Layer)**: Berhadapan langsung dengan pelanggan. Tugasnya cuma menampilkan menu, mencatat pesanan, dan menyajikan burger. Kasir **tidak boleh dan tidak perlu tahu** cara menyembelih sapi atau resep rahasia memanggang daging.
2. **Manajer Dapur (Logic/State Layer)**: Menerima tiket pesanan dari kasir, mengecek stok bahan, mengatur antrean pesanan, dan mengabari kasir saat makanan siap ("Status: Siap Saji").
3. **Koki & Bagian Logistik (Data Layer / Repository)**: Mengambil daging dari lemari pendingin (database), mengolah bumbu, dan menghasilkan burger jadi. Jika pemasok daging berganti dari Peternakan A ke Peternakan B, resep dan cara kasir melayani tamu tidak berubah sama sekali!

---

## 3. Analisis Struktur Aktual Codebase Loopin

Jika lu buka direktori `lib/`, lu bakal menemukan struktur **Feature-First**:

```
lib/
├── app.dart                   # Root konfigurasi MaterialApp & Router
├── main.dart                  # Entry point inisialisasi & ProviderScope
├── core/                      # Fondasi bersama (Cross-cutting Concerns)
│   ├── config/                # Konfigurasi Supabase
│   ├── constants/             # Warna, ukuran, batas validasi
│   ├── errors/                # Hierarki AppException
│   ├── logging/               # AppLogger
│   ├── router/                # Konfigurasi GoRouter & route guard
│   ├── theme/                 # Tema Material 3
│   ├── utils/                 # Formatter, validator, keyword generator
│   └── widgets/               # Komponen UI bersama (AppButton, AppBadge, dll)
└── features/                  # Modul fitur terisolasi
    ├── admin/
    ├── auth/
    ├── catalog/
    ├── my_products/
    ├── order/
    ├── product/
    ├── profile/
    └── report/
```

Di dalam setiap folder fitur (misal: `lib/features/order/`), terdapat sub-layer yang konsisten:
- **`models/`**: Objek data murni (misal: [`order.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/models/order.dart)).
- **`data/`**: Repository pengakses database (misal: [`order_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/data/order_repository.dart)).
- **`providers/`**: Manajemen state dan alur logika bisnis (misal: [`order_provider.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/providers/order_provider.dart)).
- **`presentation/`**: Layar UI dan widget tampilan (misal: [`my_orders_page.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/my_orders_page.dart)).

---

## 4. Code Walkthrough: Batas Lapisan (*Layer Boundaries*)

Mari kita lihat bukti aturan arsitektur di kode Loopin:

### A. Larangan Keras: Widget Dilarang Memanggil Database Langsung
Buka file [`lib/features/order/presentation/my_orders_page.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/my_orders_page.dart#L15-L35).

```dart
// Dikutip langsung dari lib/features/order/presentation/my_orders_page.dart baris 15-35
class MyOrdersPage extends ConsumerWidget {
  const MyOrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final buyerOrdersAsync = ref.watch(buyerOrdersProvider);
    final sellerOrdersAsync = ref.watch(sellerOrdersProvider);
```

#### Analisis:
Halaman UI `MyOrdersPage` sama sekali **tidak pernah mengimpor SupabaseClient** atau menulis query SQL `supabase.from('orders').select()`.
- Halaman UI hanya tahu **`ref.watch(buyerOrdersProvider)`**.
- UI hanya peduli: apakah datanya sedang *loading*, ada *error*, atau *sudah siap* ditampilkan?
- Keuntungannya: Jika besok database Supabase diganti ke REST API internal, kode UI `MyOrdersPage` **tidak perlu diubah sama sekali**.

---

### B. Isolasi Akses Data di Data Layer (Repository)
Buka file [`lib/features/order/data/order_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/data/order_repository.dart#L15-L35).

```dart
// Dikutip langsung dari lib/features/order/data/order_repository.dart baris 15-35
class SupabaseOrderRepository implements OrderRepository {
  final SupabaseClient _supabase;

  SupabaseOrderRepository({SupabaseClient? client})
      : _supabase = client ?? SupabaseConfig.client;

  @override
  Future<List<Order>> getBuyerOrders(String buyerId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('*, products(*), seller:profiles!seller_id(*)')
          .eq('buyer_id', buyerId)
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((json) => Order.fromMap(json as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error fetching buyer orders in Supabase', e, st);
      throw const ServerException('Gagal memuat daftar pesanan Anda.');
    }
  }
```

#### Analisis:
Semua detail teknis SQL, join tabel (`seller:profiles!seller_id(*)`), pemanggilan library Supabase, dan mapping error dibungkus rapat di dalam kelas `SupabaseOrderRepository`.
- Layer presentasi tidak tahu tabel apa yang di-query.
- Jika database error (misal koneksi putus), repository menangkap exception teknis dan menerjemahkannya menjadi `ServerException` yang ramah bagi pengguna.

---

## 5. Coupling & Cohesion

Dua metrik utama penentu kualitas arsitektur software:
1. **High Cohesion (Keterpaduan Tinggi)**: Setiap file/class hanya fokus pada satu hal spesifik.
   - `OrderRepository` hanya fokus mengambil dan menyimpan data order.
   - `OrderConfirmationSheet` hanya fokus menampilkan dialog konfirmasi beli.
2. **Low Coupling (Keterikatan Rendah)**: Komponen tidak saling bergantung secara kaku (*loose coupling*).
   - Antara UI dan Database dipisahkan oleh **Abstraksi Interface** `OrderRepository` dan **State Notifier** `buyerOrdersProvider`.
   - Perubahan di database tidak merembet merusak tampilan tombol di UI.

---

## 6. Common Architectural Mistakes

1. **God Widget / Massive View Controller:**
   Menulis logika fetch data, kalkulasi harga diskon, format tanggal, dan rendering tombol semuanya di dalam satu file widget `StatefulWidget`. Ini adalah anti-pattern terbesar di Flutter.
2. **Circular Dependency:**
   File A mengimpor File B, dan File B mengimpor File A. Ini tanda bahwa batas tanggung jawab lapisan lu bocor.
3. **Melewatkan Controller/Notifier:**
   Widget UI memanggil repository secara langsung tanpa state management. Akibatnya, saat data berhasil diubah, UI lain tidak ter-update otomatis.

---

## 7. Practical Exercise

1. Buka file [`lib/features/profile/presentation/profile_page.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/profile/presentation/profile_page.dart).
2. Temukan method penyimpanan profil atau penggantian foto profil.
3. Telusuri rantai panggilannya:
   - Tombol apa yang ditekan di UI?
   - Method apa yang dipanggil pada `profileNotifierProvider.notifier`?
   - Method apa yang kemudian dipanggil oleh notifier ke `ProfileRepository`?
   - Ke bucket mana foto di-upload di Supabase Storage?
4. Gambarkan alur pemanggilan ini di secarik kertas.

---

## 8. Chapter Summary

Arsitektur aplikasi bukan tentang mempersulit penulisan kode, melainkan tentang **menjaga ketenangan pikiran programmer saat aplikasi berkembang menjadi besar**.
Di Loopin:
- UI hanya bertugas menampilkan state dan menerima input.
- Riverpod Notifier mengorkestrasi logika bisnis dan alur reaktif.
- Repository mengisolasi akses database dan pemetaan data.
- Domain Model menjaga integritas data secara *immutable*.

Setelah memahami denah rumah aplikasi ini, mari kita pelajari bagaimana "jantung" aplikasi ini berdetak di **[MODULE 04 — State Management](./04-state-management.md)**! 🚀
