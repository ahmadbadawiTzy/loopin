# MODULE 15 — Engineering Practice & Assessment 🏋️📝

Teori tanpa praktik adalah sia-sia. Di modul pamungkas ini, kemampuan analisa dan engineering lu bakal diuji melalui serangkaian tantangan nyata (*Real-World Engineering Challenges*) berbasis codebase **Loopin**.

Tantangan dibagi menjadi 3 tingkat kesulitan:
- **Level 1: Beginner** (Membaca & Memahami Alur Kode).
- **Level 2: Intermediate** (Analisis Arsitektur, State, & Edge Cases).
- **Level 3: Advanced** (Troubleshooting, Refactoring, & Architectural Design).

> 💡 **PETUNJUK:** Coba jawab dan analisis sendiri terlebih dahulu sebelum membuka bagian **Kunci Jawaban & Pembahasan Mendalam** di paruh kedua modul ini!

---

## 📌 BAGIAN 1: DAFTAR TANTANGAN PRAKTIK

### Level 1: Beginner (Code Reading & Tracing)

#### Soal 1.1 — Misteri Angka Nol Rupiah
Buka file [`lib/core/utils/currency_formatter.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/currency_formatter.dart).
1. Apa output persis dari pemanggilan `CurrencyFormatter.formatRupiah(0)` dan `CurrencyFormatter.formatRupiah(150000)`?
2. Mengapa constructor class ini dibuat privat `const CurrencyFormatter._();`? Apa yang terjadi jika seorang developer pemula mencoba mengetik `final f = CurrencyFormatter();` di kodenya?

#### Soal 1.2 — Batas Karakter & Null Safety
Buka file [`lib/core/utils/validators.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/validators.dart).
1. Pada method `validateFullName(String? value)`, apa nilai yang dikembalikan jika parameter `value` bernilai `null`? Dan apa yang dikembalikan jika isinya hanya spasi `"   "`?
2. Mengapa method ini menggunakan `.trim().length` alih-alih langsung `.length`? Masalah apa yang sedang dicegah?

---

### Level 2: Intermediate (Architecture, State, & Data Flow)

#### Soal 2.1 — Mengapa UI Tidak Mau Refresh?
Bayangkan seorang programmer magang membuat halaman baru untuk mengubah status pesanan. Di dalam tombol "Selesaikan Pesanan", dia menulis kode seperti ini:
```dart
onPressed: () async {
  final repo = SupabaseOrderRepository();
  await repo.updateOrderStatus(orderId, 'completed');
  Navigator.pop(context);
}
```
1. Meskipun status pesanan di database Supabase benar-benar berubah jadi `completed`, mengapa daftar pesanan di halaman sebelumnya (`MyOrdersPage`) tidak mau refresh otomatis dan tetap menampilkan status lama?
2. Konsep arsitektur dan state management apa yang dilanggar oleh programmer magang tersebut? Bagaimana cara memperbaiki kode tersebut menggunakan Riverpod?

#### Soal 2.2 — Celah Keamanan Pembelian Produk Sendiri
Buka file [`lib/features/catalog/presentation/product_detail_page.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/presentation/product_detail_page.dart).
1. Di mana letak pengecekan agar penjual tidak bisa membeli barang dagangannya sendiri?
2. Jika ada hacker jahat yang mem-bypass kode Flutter tersebut dan mengirim HTTP request langsung ke Supabase, bagaimana sistem pertahanan database Loopin mencegah hal itu?

---

### Level 3: Advanced (Architectural Decision & Refactoring)

#### Soal 3.1 — Migrasi ke Payment Gateway Otomatis
Saat ini transaksi di Loopin menggunakan alur *Direct Agreement* (kesepakatan langsung & bantuan WhatsApp resmi admin).  
Bayangkan manajemen Loopin memutuskan untuk menambahkan pembayaran otomatis via Virtual Account & QRIS (misal: Midtrans).
1. Komponen apa saja yang perlu diubah dan komponen apa saja yang **TIDAK PERLU DIUBAH** di codebase Loopin?
2. Bagaimana prinsip **Open/Closed Principle (OCP)** dan **Repository Pattern** menyelamatkan tim developer dari keharusan merombak total tampilan UI?

---

---

## 🔑 BAGIAN 2: KUNCI JAWABAN & PEMBAHASAN MENDALAM

### Pembahasan Level 1: Beginner

#### Pembahasan 1.1:
1. **Output:**
   - `CurrencyFormatter.formatRupiah(0)` $\rightarrow$ `"Rp 0"`
   - `CurrencyFormatter.formatRupiah(150000)` $\rightarrow$ `"Rp 150.000"` (dengan pemisah ribuan titik sesuai locale `id_ID`).
2. **Private Constructor:**
   Tanda garis bawah `._()` menjadikan constructor tersebut privat. Karena seluruh method di dalam class `CurrencyFormatter` bersifat `static`, class tersebut tidak memiliki state instansiasi. Mencoba mengetik `new CurrencyFormatter()` akan menghasilkan pesan error kompilasi dari Dart analyzer: *"The class 'CurrencyFormatter' cannot be instantiated"*. Ini mencegah pemborosan alokasi objek kosong di memori RAM.

#### Pembahasan 1.2:
1. **Return Value:**
   - Jika `value == null` atau `value.trim().isEmpty`, method mengembalikan pesan error `AppStrings.valRequired` (*"Wajib diisi"*).
2. **Fungsi `.trim()`:**
   Jika user memasukkan 5 karakter spasi kosong `"     "`, nilai `.length` adalah `5` (seolah-olah lolos syarat minimal 3 huruf). Dengan memanggil `.trim()`, spasi di depan dan belakang dibuang sehingga panjangnya menjadi `0`, dan sistem dengan tepat menolak input curang tersebut.

---

### Pembahasan Level 2: Intermediate

#### Pembahasan 2.1:
1. **Penyebab UI Tidak Refresh:**
   Programmer magang tersebut membuat instansiasi repository baru secara lokal (`SupabaseOrderRepository()`) dan memanggilnya langsung di luar sistem reaktif Riverpod. Karena `buyerOrdersProvider` yang menjadi penyedia data untuk `MyOrdersPage` tidak pernah diberi tahu bahwa data di database sudah berubah, maka state di memori UI tetap memegang data lama (*stale state*).
2. **Pelanggaran & Solusi:**
   - Melanggar batas lapisan arsitektur (UI langsung memanggil repository tanpa melewati Notifier).
   - Solusi yang benar di Loopin:
     Panggil method aksi melalui Notifier:
     ```dart
     ref.read(buyerOrdersProvider.notifier).completeOrder(orderId);
     ```
     Di dalam method tersebut, setelah repository sukses mengupdate database, Notifier memanggil `ref.invalidateSelf()` untuk mereload state data terbaru secara reaktif.

#### Pembahasan 2.2:
1. **Pengecekan di Flutter:**
   Di method `_handleBuyNow()` di `ProductDetailPage`:
   `final currentUserId = ref.read(authNotifierProvider).value?.uid;`
   `if (currentUserId == product.sellerId) { ... tolak ... }`
2. **Pertahanan Database (Zero-Trust):**
   Di PostgreSQL / Supabase, keamanan ditegakkan melalui:
   - **Check Constraint:** `CHECK (buyer_id != seller_id)` pada tabel `orders`.
   - **Row Level Security (RLS) Policy:** Aturan `CREATE POLICY` pada tabel `orders` yang memverifikasi `WITH CHECK (auth.uid() = buyer_id AND buyer_id != seller_id)`. Request hacker akan ditolak mentah-mentah dengan error database `403/42501 Insufficient Privilege`.

---

### Pembahasan Level 3: Advanced

#### Pembahasan 3.1:
1. **Dampak Perubahan:**
   - **YANG BERUBAH:**
     - Menambahkan kolom status pembayaran (`payment_status`, `payment_token`, `payment_url`) di tabel database `orders`.
     - Menambahkan method baru di `OrderRepository` (misal: `Future<String> getPaymentUrl(String orderId)`).
     - Menambahkan webhook backend (Edge Function) untuk menerima callback sukses dari Midtrans.
   - **YANG TIDAK PERLU DIUBAH:**
     - Struktur model `Product`, `UserProfile`, `Category`.
     - Halaman katalog `HomePage` dan `ExplorePage`.
     - Arsitektur routing `AppRouter`.
     - Alur autentikasi pengguna.
2. **Peran OCP & Repository Pattern:**
   Karena UI `OrderDetailPage` hanya berkomunikasi dengan interface `OrderRepository`, kita hanya perlu memperluas (*extend*) kontrak repository tanpa perlu mendesain ulang tata letak kartu pesanan. UI cukup menampilkan status baru `"Menunggu Pembayaran"` sesuai nilai enum status dari model pesanan.

---

## 🎓 Selamat! Lu Telah Menyelesaikan Kurikulum Engineering Loopin!

Jika lu sudah memahami konsep-konsep dari Modul 00 hingga Modul 15, lu sekarang bukan lagi sekadar seseorang yang bisa "ngoding Flutter asal jalan". Lu sekarang memiliki **mentalitas, wawasan, dan ketelitian seorang Software Engineer profesional** yang siap merancang, membangun, dan memelihara aplikasi skala besar di industri nyata! 🚀🔥
