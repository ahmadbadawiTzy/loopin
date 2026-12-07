# MODULE 11 — Testing & Quality Assurance 🧪✅

Ada lelucon terkenal di kalangan programmer:
> *"Programmer yang tidak menulis automated test adalah programmer yang menguji kodenya langsung di tangan pengguna di production."* 💀

Menguji aplikasi secara manual (klik tombol satu per satu di HP) itu lambat, membosankan, dan tidak bisa diandalkan. Ketika aplikasi punya 20 fitur dan lu mengubah 1 baris kode di halaman profil, apakah lu sanggup menguji ulang 19 fitur lainnya secara manual setiap kali mau rilis? Tentu tidak!

Di modul ini, kita bakal membedah bagaimana strategi pengujian otomatis (*Automated Testing*) di **Loopin** dibangun hingga memiliki **33 unit & widget tests** yang lulus 100%.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Memahami **Piramida Pengujian (Test Pyramid)**: Unit Test, Widget Test, Integration Test.
2. Membaca dan menulis **Unit Test** murni dengan framework `flutter_test`.
3. Memahami konsep **Test-Driven Development (TDD)** dan siklus Red-Green-Refactor.
4. Menulis **Widget Test** menggunakan `WidgetTester` dan matcher `findsOneWidget`.
5. Menjalankan **Static Analysis** (`flutter analyze`) untuk mendeteksi potensi *code smell*.

---

## 2. Piramida Pengujian di Loopin

```mermaid
pie title Distribusi Pengujian di Loopin
    "Unit Tests (Logika Murni, Model, Validator, Formatter)" : 75
    "Widget Tests (Komponen UI Smoke Test, ProductCard)" : 20
    "Integration / Manual Tests" : 5
```

1. **Unit Test (Dasar Piramida - Cepat & Murah):** Menguji fungsi individual terkecil secara terisolasi tanpa merender UI dan tanpa koneksi internet. Berjalan dalam hitungan milidetik.
2. **Widget Test (Tengah Piramida - Menengah):** Merender satu komponen widget di lingkungan headless dan mensimulasikan interaksi klik/tap untuk memastikan teks dan icon muncul di tempat yang benar.
3. **Integration Test (Puncak Piramida - Lambat):** Menjalankan aplikasi secara utuh di emulator atau HP fisik.

---

## 3. Code Walkthrough: Menguji Logika Bisnis Nyata

### A. Unit Test Serialisasi Model
Buka file [`test/unit/models_test.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/test/unit/models_test.dart#L10-L50).

```dart
// Dikutip langsung dari test/unit/models_test.dart baris 10-50
  group('Domain Models Serialization Tests', () {
    test('Product model serialize and deserialize matches schema', () {
      final now = DateTime.now();
      final product = Product(
        id: 'prod-123',
        sellerId: 'user-456',
        sellerName: 'Budi Santoso',
        categoryId: 'cat-789',
        categoryName: 'Jaket',
        title: 'Jaket Denim Levi Vintage',
        description: 'Kondisi mulus, jarang dipakai.',
        price: 150000,
        size: 'L',
        condition: 'like_new',
        status: 'available',
        moderationStatus: 'approved',
        images: const [
          ProductImage(
            storagePath: 'product_images/user-456/prod-123/img-1.jpg',
            downloadUrl: 'https://storage.googleapis.com/test.jpg',
            sortOrder: 0,
          ),
        ],
        searchKeywords: const ['jaket', 'denim', 'levi'],
        createdAt: now,
        updatedAt: now,
      );

      final map = product.toMap();
      expect(map['title'], 'Jaket Denim Levi Vintage');
      expect(map['price'], 150000);
      expect(map['seller_id'], 'user-456');

      final fromMap = Product.fromMap('prod-123', map);
      expect(fromMap.id, 'prod-123');
      expect(fromMap.title, 'Jaket Denim Levi Vintage');
      expect(fromMap.price, 150000);
      expect(fromMap.images.length, 1);
    });
```

#### Anatomi Sebuah Test:
1. **`group(...)`**: Mengelompokkan skenario-skenario pengujian yang berhubungan ke dalam satu wadah.
2. **`test('deskripsi skenario', () { ... })`**: Unit pengujian terkecil. Deskripsi harus jelas menerangkan apa yang diuji dan ekspektasinya.
3. **Arrange**: Menyiapkan data awal (`final product = Product(...)`).
4. **Act**: Menjalankan aksi yang ingin diuji (`final map = product.toMap()`).
5. **Assert (`expect(aktual, ekspektasi)`)**: Memverifikasi apakah hasil kalkulasi sesuai dengan ekspektasi. Jika ada 1 ekspektasi yang meleset, test runner langsung membunyikan alarm merah (*FAIL*).

---

### B. Widget Test: Memverifikasi Tampilan Tanpa Menyalakan HP
Buka file [`test/widget/product_card_test.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/test/widget/product_card_test.dart#L30-L60).

```dart
// Dikutip langsung dari test/widget/product_card_test.dart
    testWidgets('renders product title, formatted price, and size badge',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductCard(
              product: testProduct,
              onTap: () {},
            ),
          ),
        ),
      );

      // Verifikasi judul baju muncul di layar
      expect(find.text('Kemeja Flanel Uniqlo'), findsOneWidget);
      // Verifikasi harga terformat Rupiah
      expect(find.text('Rp 85.000'), findsOneWidget);
      // Verifikasi badge ukuran muncul
      expect(find.text('M'), findsOneWidget);
    });
```

#### Keajaiban `WidgetTester`:
`tester.pumpWidget(...)` merender widget di memori CPU dalam hitungan sekejap mata. Dengan matcher `find.text(...)`, kita bisa memastikan bahwa logika pemformatan harga dan teks judul benar-benar tertera di layar tanpa ada elemen yang terpotong.

---

## 4. Cara Menjalankan QA Test Suite di Loopin

Sebagai engineer, jalankan dua perintah sakti ini di terminal sebelum melakukan commit:

1. **Static Analysis (Memeriksa Kerapian & Potensi Bug Sintaksis):**
   ```bash
   flutter analyze
   ```
   *Ekspektasi:* `No issues found!`
2. **Automated Test Suite (Menjalankan Seluruh 33 Skenario):**
   ```bash
   flutter test
   ```
   *Ekspektasi:* `All tests passed!`

---

## 5. Practical Exercise

1. Buka file [`test/unit/order_marketplace_test.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/test/unit/order_marketplace_test.dart).
2. Lihat bagaimana URL bantuan WhatsApp admin diuji:
   - Apakah link mengandung nomor resmi admin Loopin?
   - Apakah pesan default sudah memuat nomor pesanan `order_number`?
3. Coba ubah nomor telepon di test tersebut secara sengaja, lalu jalankan `flutter test test/unit/order_marketplace_test.dart`. Amati bagaimana test menangkap ketidakcocokan tersebut!

---

## 6. Chapter Summary

Testing bukan beban tambahan, melainkan **jaring pengaman (safety net) bagi seorang Software Engineer**:
- **Unit Test** memastikan setiap fungsi matematika, parsing, dan aturan bisnis bekerja presisi.
- **Widget Test** memastikan antarmuka pengguna tidak salah menampilkan label atau badge.
- **Static Analysis** menjaga standar kode tetap bersih dan bebas dari dead-code atau warning.

Setelah menguasai penjaminan kualitas kode, mari kita pelajari arsitektur rendering UI di **[MODULE 12 — UI Architecture & Lifecycle](./12-ui-architecture-lifecycle.md)**! 🚀
