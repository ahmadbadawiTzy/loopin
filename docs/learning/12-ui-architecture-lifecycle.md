# MODULE 12 — UI Architecture & Lifecycle 📱🎨

Di Flutter, kita sering mendengar mantra sakti:
> *"Everything is a Widget."*  
> (Segala sesuatu di Flutter adalah sebuah Widget).

Tombol itu widget, teks itu widget, layout kolom itu widget, bahkan padding dan animasi juga widget. Namun, jika lu tidak memahami **bagaimana Flutter merender widget tersebut di balik layar**, aplikasi lu bisa mengalami *jank* (patah-patah), memori bengkak, atau widget me-rebuild dirinya sendiri ratusan kali per detik tanpa lu sadari.

Di modul ini, kita bakal membedah **arsitektur antarmuka (UI Architecture)**, siklus hidup komponen (*Widget Lifecycle*), perancangan sistem komponen yang dapat digunakan ulang (*Reusable Components*), serta routing deklaratif dengan `go_router` di Loopin.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Memahami arsitektur internal Flutter: **Widget Tree**, **Element Tree**, dan **RenderObject Tree**.
2. Membedakan siklus hidup antara **`StatelessWidget`**, **`StatefulWidget`**, dan **`ConsumerWidget`**.
3. Merancang komponen UI yang reusable dan konsisten di folder `core/widgets/`.
4. Menguasai arsitektur navigasi deklaratif menggunakan **`go_router`** dan **`ShellRoute`**.
5. Menerapkan tata letak responsif (*Responsive Design*) untuk layar HP dan Tablet/Desktop.

---

## 2. Arsitektur Rendering Flutter: Tiga Pohon (Three Trees)

Banyak pemula mengira ketika mereka membuat `Container()`, Flutter langsung menggambar kotak itu di GPU HP. Padahal prosesnya jauh lebih cerdas:

```mermaid
flowchart LR
    WT[Widget Tree<br>Immutable Blueprint<br>Murah & Ringan] -->|Menciptakan / Mengonfigurasi| ET[Element Tree<br>Lifecycle Manager<br>Menghubungkan Objek]
    ET -->|Mengontrol & Mengukur| RT[RenderObject Tree<br>Painting & Layout<br>Mahal & Dioptimasi]
```

1. **Widget Tree**: Hanyalah konfigurasi cetak biru (*blueprint*) yang bersifat immutable (dibuat dan dibuang berkali-kali dengan sangat cepat dan murah).
2. **Element Tree**: Struktur di balik layar yang mengelola siklus hidup (*lifecycle*) dan memegang status (*state*).
3. **RenderObject Tree**: Objek yang benar-benar melakukan kalkulasi geometri ukuran (width/height), posisi koordinat piksel, dan proses melukis (*painting*) ke layar HP.

---

## 3. Komponen UI Reusable di Loopin

Salah satu tanda kode amatir adalah membuat tombol dengan `InkWell` + `Container` + `BoxDecoration` yang berulang-ulang di puluhan file berbeda dengan warna dan radius yang sedikit beda. Saat desainer meminta: *"Tolong semua sudut tombol diubah jadi radius 12px"*, programmer tersebut harus mengedit 40 file!

Di Loopin, seluruh komponen visual standar dibungkus terpusat di folder [`lib/core/widgets/`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/):

### Bedah Komponen: `AppButton`
Buka file [`lib/core/widgets/app_button.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/app_button.dart#L10-L45).

```dart
// Dikutip langsung dari lib/core/widgets/app_button.dart
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final Color? backgroundColor;
  final IconData? icon;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.backgroundColor,
    this.icon,
  });
```

#### Keuntungan Desain Komponen:
1. **Handling Loading State Otomatis**: Lu tidak perlu membuat `if (isLoading) CircularProgressIndicator()` di setiap form. Cukup kirim parameter `isLoading: true`, dan `AppButton` otomatis menonaktifkan klik dan menampilkan spinner loading di tengah tombol.
2. **Design System Consistency**: Mengambil warna primer dari `AppTheme` dan elevasi Material 3 yang seragam di seluruh aplikasi.

---

## 4. Navigasi & ShellRoute (Bottom Navigation Bar)

Aplikasi Loopin memiliki bilah navigasi bawah (*Bottom Navigation Bar*) yang tetap berada di layar saat user berpindah antara tab Beranda, Jelajah, Tambah Produk, Pesanan Saya, dan Profil.

Bagaimana cara mengimplementasikannya tanpa me-rebuild seluruh layar dari nol?  
Jawabannya: **`ShellRoute` di GoRouter**.

Buka file [`lib/core/router/app_router.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/router/app_router.dart#L40-L75).

```dart
// Dikutip langsung dari lib/core/router/app_router.dart
  ShellRoute(
    builder: (context, state, child) {
      return MainShell(child: child);
    },
    routes: [
      GoRoute(
        path: RoutePaths.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: RoutePaths.explore,
        builder: (context, state) => const ExplorePage(),
      ),
      // ... rute tab lainnya ...
    ],
  ),
```

#### Analisis:
- `MainShell` bertindak sebagai "bingkai cangkang" yang menampung `NavigationBar`.
- Ketika user mengklik tab Jelajah, hanya widget `child` di dalam cangkang yang ditukar menjadi `ExplorePage`. Navigasi bawah tidak berkedip atau ter-reload ulang!

---

## 5. Practical Exercise

1. Buka file [`lib/core/widgets/app_badge.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/app_badge.dart).
2. Lihat bagaimana badge status pakaian (`Tersedia`, `Terjual`, `Pending`, `Disetujui`) dirancang menggunakan warna-warna semantik.
3. Buka file [`lib/core/widgets/responsive_layout.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/responsive_layout.dart). Bagaimana widget tersebut menggunakan `LayoutBuilder` untuk membedakan tampilan layar HP (< 600px) dan layar Tablet/Desktop?

---

## 6. Chapter Summary

Arsitektur UI yang matang menghemat waktu dan menghasilkan aplikasi yang mulus:
- **Pemisahan Tiga Pohon (Widget-Element-RenderObject)** adalah rahasia performa tinggi Flutter.
- **Reusable Core Widgets (`AppButton`, `AppBadge`)** menegakkan konsistensi Design System.
- **Declarative Shell Routing** memberikan pengalaman navigasi tab yang mulus tanpa kedipan layar.

Setelah memahami bagaimana antarmuka dibangun dan dirender, mari kita jelajahi level terdalam rekayasa sistem di **[MODULE 13 — Advanced Software Engineering](./13-advanced-engineering.md)**! 🚀
