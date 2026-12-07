# MODULE 08 — Asynchronous Programming ⏱️🧵

Pernah nggak lu pakai aplikasi Android, terus pas lagi loading data atau upload foto, layarnya tiba-tiba macet total (*freeze*), tombol nggak bisa dipencet, dan muncul popup menyebalkan: *"App is Not Responding (ANR)"*?

Penyebabnya hampir selalu sama: **Developer menjalankan operasi berat di Main Thread (UI Thread) secara Synchronous (memblokir alur).**

Di Flutter dan Dart, eksekusi kode berjalan di sebuah single thread dengan mekanisme **Event Loop**. Agar aplikasi lu tetap mulus bergerak di 60 atau 120 FPS tanpa patah-patah, semua operasi I/O (seperti request ke internet, baca database, atau kompres gambar) **WAJIB dijalankan secara Asynchronous**.

Di modul ini, kita bakal membedah bagaimana `Future`, `Stream`, `async/await`, dan penanganan *Race Condition* diterapkan di Loopin.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Memahami cara kerja **Single Thread & Event Loop** di Dart.
2. Membedakan operasi **Synchronous** (blocking) vs **Asynchronous** (non-blocking).
3. Menguasai penggunaan **`Future`** dan keyword **`async` / `await`**.
4. Memahami aliran data berkelanjutan menggunakan **`Stream`**.
5. Menjelaskan fenomena **Race Condition** dan teknik mencegahnya dengan *Debounce*.

---

## 2. Event Loop Analogi: Kasir Kafe Modern

```mermaid
sequenceDiagram
    participant UI as Main / UI Thread
    participant Loop as Dart Event Loop
    participant Network as Background I/O (Supabase)

    UI->>Loop: User tap "Ambil Produk" (Task A)
    Loop->>Network: Kirim HTTP Request ke Supabase
    Note over UI: Main Thread TETAP BEBAS!<br>Animasi & Scroll jalan mulus 60 FPS
    UI->>Loop: User scroll list (Task B)
    Loop->>UI: Render frame animasi scroll
    Network-->>Loop: Data Supabase Tiba (Response 200)
    Loop->>UI: Kembalikan List<Product> & Gambar Ulang UI
```

### Analogi Kasir Kafe (Synchronous vs Asynchronous):
- **Kasir Synchronous (Kuno):** Pelanggan memesan kopi. Kasir berdiri diam menunggu koki menyeduh kopi selama 5 menit. Selama 5 menit itu, antrean di belakang macet total, tidak ada yang bisa memesan.
- **Kasir Asynchronous (Modern / Dart):** Pelanggan memesan kopi. Kasir langsung memberikan nomor antrean pager (disebut **`Future`**), lalu kasir langsung melayani pelanggan berikutnya tanpa menunggu kopinya selesai. Ketika pager bergetar (data selesai diambil dari server), pelanggan baru maju mengambil kopinya.

---

## 3. Code Walkthrough di Codebase Loopin

### A. Penggunaan `async/await` dan Penanganan Error Terstruktur
Buka file [`lib/features/product/data/product_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/product/data/product_repository.dart#L98-L135).

```dart
// Dikutip langsung dari lib/features/product/data/product_repository.dart baris 98-135
  @override
  Future<void> createProduct(Product product) async {
    try {
      final sellerProfile = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', product.sellerId)
          .maybeSingle();

      if (sellerProfile?['role'] == 'admin') {
        throw const PermissionException(
          'Akun Admin tidak diizinkan untuk menjual produk pakaian.',
        );
      }

      final keywords = KeywordGenerator.generateKeywords(product.title);
      final productData = <String, dynamic>{
        'id': product.id,
        'seller_id': product.sellerId,
        // ... field data lainnya ...
      };

      await _supabase.from('products').insert(productData);
      // ... upload relasi images ...
    } catch (e, st) {
      if (e is AppException) rethrow;
      AppLogger.error('Error creating product in Supabase', e, st);
      throw const ServerException('Gagal menambahkan produk baru.');
    }
  }
```

#### Analisis Engineering:
1. **`Future<void>`**: Mengindikasikan bahwa fungsi ini tidak langsung selesai saat dipanggil. Ia mengembalikan "janji" (*promise*) bahwa di masa depan fungsi ini akan selesai tanpa return value (`void`).
2. **`await` Keyword**: Memberitahu eksekutor Dart: *"Tunda eksekusi baris berikutnya di fungsi ini sampai data dari Supabase selesai diterima. Sembari menunggu, bebaskan Main Thread agar user tetap bisa berinteraksi dengan UI."*
3. **`rethrow` Keyword**: Perhatikan baris `if (e is AppException) rethrow;`. Jika error yang terjadi adalah `PermissionException` (Admin dilarang jualan), kita tidak membungkusnya kembali menjadi generic error, melainkan melemparnya langsung ke layer atas agar UI bisa menampilkan pesan spesifik tersebut.

---

### B. Mencegah Race Condition dengan Debounce Pencarian
Apa itu **Race Condition**?  
Bayangkan user mengetik di kolom pencarian:
1. User mengetik huruf `"j"` $\rightarrow$ Request A dikirim ke server.
2. User mengetik lagi `"jaket"` $\rightarrow$ Request B dikirim ke server.
Karena fluktuasi jaringan, bisa saja Request B selesai dalam 100 ms, tapi Request A yang lambat baru selesai dalam 500 ms. Hasilnya? Layar menampilkan hasil pencarian untuk huruf `"j"`, padahal user sedang mencari `"jaket"`!

#### Solusi di Loopin: Debounce Timer
Buka file [`lib/core/constants/app_constants.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/constants/app_constants.dart#L36).
```dart
static const int searchDebounceMs = 400;
```
Di controller pencarian katalog: setiap kali user menekan tombol keyboard, aplikasi menunggu jeda selama **400 milidetik**. Jika dalam rentang waktu itu user masih terus mengetik, request sebelumnya dibatalkan. Request ke database hanya benar-benar dikirim saat user sudah selesai mengetik. Ini menghemat kuota query dan memusnahkan potensi race condition.

---

## 4. `Future` vs `Stream`

Di Dart, operasi asinkron terbagi dua:
- **`Future<T>`**: Menghasilkan **SATU NILAI TUNGGAL** di masa depan (misal: mengambil detail 1 produk, login akun, upload foto).
- **`Stream<T>`**: Menghasilkan **ALIRAN BANYAK NILAI BERKELANJUTAN** seiring berjalannya waktu (misal: status koneksi internet online/offline, streaming chat realtime, atau event listener perubahan auth session di Supabase).

---

## 5. Practical Exercise

1. Buka file [`lib/features/auth/data/auth_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/data/auth_repository.dart).
2. Cari method `signInWithGoogle()`.
3. Hitung ada berapa pemanggilan berurutan yang menggunakan keyword `await`:
   - `await _googleSignIn.signIn()`
   - `await googleUser.authentication`
   - `await _supabase.auth.signInWithIdToken(...)`
4. Jelaskan apa yang terjadi jika user tiba-tiba membatalkan dialog pemilihan akun Google (menekan tombol back).

---

## 6. Chapter Summary

Pemrograman Asinkron adalah kunci dari performa aplikasi mobile yang responsif:
- Single thread di Dart tidak menjadi hambatan berkat arsitektur **Event Loop**.
- **`async/await`** membuat kode non-blocking terbaca rapi layaknya kode sinkron biasa tanpa *callback hell*.
- **`Debounce`** mengamankan sistem dari lonjakan request berlebih dan bug *race condition*.

Setelah menguasai mekanika asinkron, mari kita bedah alur komprehensif dari hulu ke hilir pada fitur-fitur nyata Loopin di **[MODULE 09 — Application & Data Flow](./09-application-data-flow.md)**! 🚀
