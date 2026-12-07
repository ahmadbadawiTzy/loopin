# MODULE 04 — State Management (Riverpod) 🔄⚡

Kalau lu tanya ke 100 developer Flutter: *"Apa hal paling membingungkan saat pertama kali belajar Flutter?"*, mayoritas bakal menjawab: **State Management**.

Kenapa? Karena di Flutter, tampilan UI bersifat **deklaratif**. Artinya:
> **UI adalah cerminan dari State: `UI = f(State)`**

Lu tidak bisa mengubah teks di layar dengan cara imperatif kuno seperti di JavaScript DOM (`document.getElementById("status").innerText = "Terjual"`). Di Flutter, jika lu mau teks di layar berubah, **lu harus mengubah datanya (State-nya)**, dan biarkan framework Flutter menggambar ulang (*rebuild*) widget yang bersangkutan secara otomatis.

Di project **Loopin**, state management dikelola menggunakan **Flutter Riverpod** (`flutter_riverpod`). Di modul ini, kita bakal membedah bagaimana mekanismenya bekerja secara reaktif dan aman.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Menjelaskan perbedaan antara **Ephemeral/Local State** dan **App/Shared State**.
2. Memahami peran **`ProviderScope`**, **`ConsumerWidget`**, dan **`WidgetRef`**.
3. Membedakan fungsi **`ref.watch()`**, **`ref.read()`**, dan **`ref.listen()`**.
4. Memahami struktur **`AsyncNotifier`** dan tri-state **`AsyncValue`** (`loading`, `data`, `error`).
5. Menjelaskan bagaimana sinkronisasi state antar-layar terjadi tanpa *glitch*.

---

## 2. Conceptual Foundation & Analogi Sederhana

```mermaid
sequenceDiagram
    autonumber
    actor User as Pengguna (Buyer)
    participant UI as OrderConfirmationSheet (UI)
    participant Notifier as BuyerOrdersNotifier (Riverpod)
    participant Repo as OrderRepository (Data)
    participant DB as Supabase Database

    User->>UI: Klik "Konfirmasi & Buat Pesanan"
    UI->>Notifier: ref.read(buyerOrdersProvider.notifier).createOrder(...)
    Note over Notifier: State berubah jadi AsyncLoading
    Notifier-->>UI: UI otomatis menampilkan Spinner Loading
    Notifier->>Repo: createOrder(order)
    Repo->>DB: INSERT into orders
    DB-->>Repo: Success
    Repo-->>Notifier: Order Berhasil
    Note over Notifier: Fetch ulang & update State ke AsyncData([newOrder, ...])
    Notifier-->>UI: UI otomatis rebuild menampilkan Daftar Pesanan Baru
    UI-->>User: Tampilkan SnackBar Sukses & Pindah Halaman
```

### Analogi Saluran Radio (Radio Broadcast)
- **State Notifier**: Seperti stasiun pemancar radio (misal: "Radio Loopin FM"). Tugasnya menyiarkan kabar terbaru (misal: "Baju Denim ini baru saja dibeli seseorang!").
- **Widget UI**: Seperti radio penerima di mobil lu.
- **`ref.watch()`**: Menyetel antena mobil ke frekuensi radio Loopin. Kapan pun stasiun radio mengubah siaran, pengeras suara di mobil lu langsung memperdengarkan suara baru seketika itu juga.
- **`ref.read()`**: Seperti menekan tombol klakson di mobil. Lu cuma mau memicu suatu aksi satu kali tanpa perlu terus-menerus mendengarkan siaran radio.

---

## 3. Jenis State di Codebase Loopin

### A. Ephemeral / Local State (`setState`)
State yang **hanya penting untuk satu widget itu sendiri** dan tidak ada hubungannya dengan widget lain.
- **Contoh di Loopin:** Toggle lihat/sembunyikan kata sandi (ikon mata), animasi transisi tab, atau controller input teks di form.
- **Implementasi:** Cukup menggunakan `StatefulWidget` standar bawaan Flutter.

### B. Shared / Application State (Riverpod)
State yang **mempengaruhi banyak halaman atau fitur**.
- **Contoh di Loopin:**
  - Status autentikasi user (apakah sedang login, role admin atau user biasa).
  - Daftar produk di katalog beranda.
  - Daftar pesanan aktif pembeli.
  - Jumlah notifikasi laporan pelanggaran yang belum dibaca admin.

---

## 4. Code Walkthrough: Implementasi Nyata Riverpod di Loopin

Mari kita bedah langsung implementasi di modul pesanan.

### Langkah 1: Membangun State Notifier (`AsyncNotifier`)
Buka file [`lib/features/order/providers/order_provider.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/providers/order_provider.dart#L25-L65).

```dart
// Dikutip langsung dari lib/features/order/providers/order_provider.dart baris 25-65
class BuyerOrdersNotifier extends AsyncNotifier<List<Order>> {
  @override
  Future<List<Order>> build() async {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.value;
    if (user == null) return [];

    final repository = ref.watch(orderRepositoryProvider);
    return repository.getBuyerOrders(user.uid);
  }

  Future<Order> createOrder({
    required Product product,
    required String notes,
  }) async {
    final authState = ref.read(authNotifierProvider);
    final user = authState.value;
    if (user == null) {
      throw const AuthException('Silakan login terlebih dahulu untuk bertransaksi.');
    }

    final repository = ref.read(orderRepositoryProvider);
    // ... validasi & instansiasi Order ...
    await repository.createOrder(order);

    // Otomatis refresh state pesanan pembeli
    ref.invalidateSelf();
    return order;
  }
}
```

#### Analisis Engineering:
1. **`class BuyerOrdersNotifier extends AsyncNotifier<List<Order>>`**:
   State yang dikelola adalah daftar objek `List<Order>`. Karena mengambil data dari internet butuh waktu (asinkron), kita menggunakan `AsyncNotifier`.
2. **`build()` Method**:
   Method ini dijalankan pertama kali secara otomatis saat provider diakses.
   Perhatikan baris: `final authState = ref.watch(authNotifierProvider);`
   Ini disebut **Provider Dependency**. Jika user tiba-tiba *Logout*, `authNotifierProvider` berubah, dan secara otomatis `BuyerOrdersNotifier` akan mengeksekusi ulang `build()` dan mengosongkan daftar pesanan! Lu tidak perlu menulis listener manual yang rawan bocor memori (*memory leak*).
3. **`ref.invalidateSelf()`**:
   Setelah order baru berhasil dibuat di database Supabase, kita memanggil `ref.invalidateSelf()`. Ini memberi sinyal ke Riverpod: *"Hei, cache data pesanan gue udah basi, tolong ambil data terbaru dari database sekarang!"*.

---

### Langkah 2: Mengonsumsi State di Halaman UI (`ConsumerWidget`)
Buka file [`lib/features/order/presentation/my_orders_page.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/my_orders_page.dart#L30-L55).

```dart
// Dikutip langsung dari lib/features/order/presentation/my_orders_page.dart baris 30-55
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final buyerOrdersAsync = ref.watch(buyerOrdersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Saya')),
      body: buyerOrdersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text('Gagal memuat pesanan: $err'),
        ),
        data: (orders) {
          if (orders.isEmpty) {
            return const EmptyView(message: 'Belum ada transaksi');
          }
          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) => OrderCard(order: orders[index]),
          );
        },
      ),
    );
  }
```

#### Keindahan Pattern `.when()` pada `AsyncValue`:
Coba perhatikan betapa elegannya kode UI di atas:
- Riverpod memaksa programmer untuk menangani **3 kondisi mutlak**:
  1. `loading`: Apa yang mau ditampilkan saat data lagi dimuat? (misal spinner / shimmer).
  2. `error`: Apa yang mau ditampilkan kalau koneksi mati atau server down?
  3. `data`: Apa yang mau ditampilkan kalau data sukses didapat?
- Pola ini menghilangkan kemungkinan bug layar putih (*blank screen*) atau crash akibat mencoba membaca list yang datanya belum selesai di-download dari server.

---

## 5. Kapan Pakai `ref.watch()`, `ref.read()`, atau `ref.listen()`?

Ini aturan emas yang sering dilanggar pemula:

| Method | Kapan Digunakan? | Tempat Pemanggilan yang Sah |
|---|---|---|
| **`ref.watch()`** | Ketika UI **ingin digambar ulang** setiap kali nilai state berubah. | Di dalam method `build()` milik widget. |
| **`ref.read()`** | Ketika ingin memicu method aksi satu kali (event handler). | Di dalam callback tombol (`onPressed: () => ref.read(...)`). |
| **`ref.listen()`** | Ketika ingin memicu efek samping (*side-effects*) seperti membuka dialog, SnackBar, atau navigasi layar saat state berubah. | Di dalam method `build()`. |

> ⚠️ **PERINGATAN:** Dilarang keras menggunakan `ref.read()` di dalam method `build()`, karena widget lu tidak akan bereaksi saat data berubah! Sebaliknya, jangan pernah pakai `ref.watch()` di dalam callback `onPressed`, karena bisa menyebabkan *rebuild loop* yang mematikan performa.

---

## 6. Common Mistakes

1. **Lupa membungkus aplikasi dengan `ProviderScope`:**
   Di [`lib/main.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/main.dart#L11), aplikasi wajib dibungkus `runApp(const ProviderScope(child: LoopinApp()))`. Tanpa ini, Riverpod tidak bisa menyimpan state di memori.
2. **Menyimpan State di Variable Global Biasa:**
   Membuat variabel `List<Product> allProducts = []` di luar class. Ini sangat berbahaya karena data bisa dimutasi secara liar tanpa memicu UI update.
3. **Overusing Riverpod untuk State Form Lokal:**
   Membuat provider Riverpod hanya untuk mencatat apakah checkbox "Ingat Saya" dicentang atau tidak. Gunakan `ValueNotifier` atau `StatefulWidget` biasa untuk state lokal kecil.

---

## 7. Practical Exercise

1. Buka file [`lib/features/catalog/providers/catalog_provider.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/providers/catalog_provider.dart).
2. Temukan provider filter katalog (kategori aktif, keyword pencarian, dan rentang harga).
3. Analisis bagaimana provider daftar produk beranda mendengarkan (*watch*) perubahan dari provider filter tersebut.
4. Apa yang terjadi pada daftar produk ketika pengguna memilih chip kategori "Jaket"?

---

## 8. Chapter Summary

State Management bukan sekadar tempat menaruh variabel bersama, melainkan **sistem saraf lalu lintas data di aplikasi lu**.
Di Loopin:
- **Riverpod** menjamin reaktivitas data tanpa risiko memory leak.
- **`AsyncValue`** memusnahkan potensi runtime crash melalui penanganan kondisi loading, data, dan error yang ketat.
- Pemisahan antara `ref.watch` (tampilan) dan `ref.read` (interaksi aksi) menjaga performa rendering aplikasi tetap stabil pada 60/120 fps.

Setelah memahami bagaimana data hidup dan mengalir, mari kita pelajari prinsip-prinsip desain software kelas dunia di **[MODULE 05 — SOLID Principles](./05-solid-principles.md)**! 🚀
