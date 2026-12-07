# MODULE 09 — Application & Data Flow 🌊🔄

Di modul-modul sebelumnya, kita sudah membedah satu per satu potongan puzzle: Model, Repository, Riverpod Provider, Database, dan Widget UI.

Sekarang, saatnya kita menyatukan semua potongan tersebut dan melihat bagaimana **data mengalir secara nyata dari ujung jari pengguna, menembus lapisan logika dan repository, masuk ke server database cloud di internet, lalu memantul kembali menjadi pembaruan visual di layar HP.**

Di modul ini, kita bakal membedah **3 alur fitur utama Loopin** secara mendalam (*End-to-End Tracing*).

---

## 1. Tiga Alur Utama yang Dibedah

1. **Alur 1: Autentikasi & Guard Routing Pengguna** (Login Email/Password $\rightarrow$ Session Sync $\rightarrow$ Dashboard Redirect).
2. **Alur 2: Transaksi Marketplace In-App** (Buka Produk $\rightarrow$ Beli $\rightarrow$ Validasi Self-Order $\rightarrow$ Insert DB $\rightarrow$ Buka Pesanan Saya).
3. **Alur 3: Moderasi Produk Admin** (Admin Buka Antrean $\rightarrow$ Approve/Reject $\rightarrow$ Update Status Produk $\rightarrow$ Log Audit).

---

## 2. Alur 1: Autentikasi Pengguna & Route Guards

Bagaimana aplikasi tahu kapan harus menampilkan layar Login dan kapan harus langsung melempar user ke Beranda?

```mermaid
sequenceDiagram
    autonumber
    actor User as Pengguna
    participant UI as LoginPage
    participant Notifier as AuthNotifier (Riverpod)
    participant Repo as AuthRepository
    participant Router as AppRouter (GoRouter)
    participant DB as Supabase Auth

    User->>UI: Input email/password & Tap "Masuk"
    UI->>Notifier: ref.read(authNotifierProvider.notifier).signInWithEmail(...)
    Notifier->>Repo: signInWithEmail(email, password)
    Repo->>DB: supabase.auth.signInWithPassword(...)
    DB-->>Repo: Return AuthResponse (User & Token)
    Repo->>DB: Fetch user profile (role: 'user' / 'admin')
    DB-->>Repo: Return UserProfile
    Repo-->>Notifier: Return AppAuthUser
    Notifier->>Notifier: Update state = AsyncData(user)
    Note over Router: GoRouter mendengarkan perubahan authNotifierProvider via refreshListenable
    Router->>Router: Eksekusi redirect logic: user sudah login -> lempar ke '/'
    Router-->>UI: Navigasi otomatis ke HomePage
```

### Penjelasan Titik Kritis:
Buka file [`lib/core/router/app_router.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/router/app_router.dart).
Di sana terdapat logika **`redirect`**:
```dart
// Jika user belum login dan mencoba masuk ke halaman admin atau tambah produk,
// router otomatis membelokkan layar ke '/login'.
// Jika user biasa mencoba masuk ke rute '/admin',
// router otomatis menendang kembali ke beranda '/'.
```
Inilah yang disebut **Declarative Security Routing**. Keamanan navigasi diatur terpusat di router, bukan dicek manual satu per satu di setiap tombol tombol halaman.

---

## 3. Alur 2: Pembuatan Pesanan In-App Marketplace

Bagaimana alur transaksi terjadi ketika pembeli menyepakati harga baju preloved?

```mermaid
sequenceDiagram
    autonumber
    actor Buyer as Pembeli
    participant UI as ProductDetailPage
    participant Sheet as OrderConfirmationSheet
    participant Notifier as BuyerOrdersNotifier
    participant Repo as OrderRepository
    participant DB as Supabase orders table

    Buyer->>UI: Tap "Beli Sekarang"
    UI->>UI: Cek: Apakah Buyer ID == Seller ID?
    alt Buyer adalah Seller Sendiri
        UI-->>Buyer: Tampilkan SnackBar "Anda tidak dapat membeli produk milik sendiri"
    else Validasi Lolos
        UI->>Sheet: Munculkan BottomSheet Konfirmasi Pesanan
        Buyer->>Sheet: Isi Catatan & Tap "Konfirmasi Pesanan"
        Sheet->>Notifier: createOrder(product: product, notes: notes)
        Notifier->>Repo: createOrder(order)
        Repo->>DB: INSERT into orders (order_number, agreed_price, status)
        DB-->>Repo: Order Terbuat (ID: LP-20261030-XXXX)
        Repo-->>Notifier: Success
        Notifier->>Notifier: ref.invalidateSelf()
        Sheet-->>Buyer: Tutup Sheet, Buka Halaman MyOrdersPage & Info CS Admin
    end
```

### Bukti Validasi Bisnis di Codebase:
Buka file [`lib/features/catalog/presentation/product_detail_page.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/presentation/product_detail_page.dart#L180-L210).

```dart
// Dikutip langsung dari lib/features/catalog/presentation/product_detail_page.dart
  void _handleBuyNow(BuildContext context, WidgetRef ref, Product product) {
    final currentUserId = ref.read(authNotifierProvider).value?.uid;
    if (currentUserId == product.sellerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda tidak dapat membeli produk milik sendiri.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    // Tampilkan OrderConfirmationSheet...
  }
```

---

## 4. Alur 3: Moderasi Produk Admin & Audit Log

Bagaimana alur ketika admin menyetujui baju bekas yang baru diunggah pengguna?

```mermaid
sequenceDiagram
    autonumber
    actor Admin as Admin
    participant UI as AdminProductsPage
    participant Notifier as AdminNotifier
    participant Repo as AdminRepository
    participant DB as Supabase PostgreSQL

    Admin->>UI: Tap tombol centang hijau "Setujui Produk"
    UI->>Notifier: ref.read(adminNotifierProvider.notifier).approveProduct(productId)
    Notifier->>Repo: approveProduct(productId, adminId)
    Note over Repo: Menjalankan 2 Operasi Transaksional:
    Repo->>DB: 1. UPDATE products SET moderation_status = 'approved', status = 'available'
    Repo->>DB: 2. INSERT into admin_logs (admin_id, action: 'approve_product', target_id: productId)
    DB-->>Repo: Sukses
    Repo-->>Notifier: Selesai
    Notifier->>Notifier: Refresh state antrean produk admin
    UI-->>Admin: Produk hilang dari antrean pending & berpindah ke tab disetujui
```

### Bukti Transaksi di Codebase:
Buka file [`lib/features/admin/data/admin_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/data/admin_repository.dart#L50-L80).
Perhatikan bahwa repository **tidak hanya mengupdate status produk**, tetapi secara disiplin mencatat audit log ke tabel `admin_logs`.
Ini adalah standar wajib aplikasi komersial: **Setiap aksi destruktif atau pengubahan data oleh admin harus memiliki jejak audit (*audit trail*) siapa pelakunya, kapan dilakukan, dan alasannya.**

---

## 5. Chapter Summary

Dengan menelusuri ketiga alur di atas, lu bisa melihat pola konsisten di seluruh aplikasi Loopin:
1. **User Action (Tap/Input)** diterima oleh Widget UI.
2. **Defensive Validation** dilakukan di awal untuk mencegah operasi ilegal (misal beli produk sendiri).
3. **Provider / Notifier** mengambil alih tugas orkestrasi asinkron dan mengubah status menjadi loading.
4. **Repository** mengurus komunikasi jaringan, query database, dan error handling teknis.
5. **Database (Supabase)** mengeksekusi mutasi dengan perlindungan Row Level Security.
6. **State Reaktif** diperbarui, memicu UI untuk merender hasil akhir kepada pengguna secara instan.

Setelah memahami bagaimana data mengalir normal, mari kita pelajari bagaimana sistem bertahan saat terjadi kegagalan di **[MODULE 10 — Error Handling & Validation](./10-error-handling-validation.md)**! 🚀
