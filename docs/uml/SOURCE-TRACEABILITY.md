# Source Traceability Matrix — Loopin UML & Architecture Diagrams

Dokumen ini menghubungkan setiap elemen, diagram, dan relasi UML secara presisi dengan **source file** aktual di dalam codebase Loopin sebagai bukti autentikasi reverse engineering.

---

## 1. Traceability Table

| Kategori Diagram | File Diagram | Elemen UML / Relasi | File Sumber (Codebase Loopin) | Bukti Implementasi / Evidence |
|---|---|---|---|---|
| **Use Case Diagram** | `01-use-case-diagram.puml` | Role: Guest, User, Admin | `lib/features/auth/models/user_profile.dart`<br>`lib/core/router/app_router.dart` | Getter `isAdmin`, pemeriksaan role `'admin'` / `'user'`, route redirect guard. |
| **Use Case Diagram** | `01-use-case-diagram.puml` | UC13: Buat Pesanan (Direct Agreement) | `lib/features/order/presentation/widgets/order_confirmation_sheet.dart`<br>`lib/features/order/providers/order_provider.dart` | BottomSheet interaksi pesanan, method `createOrder(...)`. |
| **Activity Diagram** | `02-activity-authentication.puml` | Google OAuth & Email/Password Sign-In | `lib/features/auth/data/auth_repository.dart` | Method `signInWithGoogle()`, `signInWithEmail()`, pengecekan `account_status`. |
| **Activity Diagram** | `02-activity-core-features.puml` | Transaksi Beli & Validasi Self-Order | `lib/features/catalog/presentation/product_detail_page.dart`<br>`lib/features/order/data/order_repository.dart` | Pengecekan `buyerId != sellerId`, generate nomor pesanan `LP-YYYYMMDD-XXXX`. |
| **Class Diagram** | `03-class-domain-model.puml` | `Product`, `ProductImage`, `UserProfile`, `Order`, `Category`, `Report`, `AdminLog` | `lib/features/catalog/models/product.dart`<br>`lib/features/auth/models/user_profile.dart`<br>`lib/features/order/models/order.dart`<br>`lib/features/catalog/models/category.dart` | Deklarasi class, properties immutable, getters derivasi status, `toMap()`, `fromMap()`. |
| **Class Diagram** | `03-class-data-layer.puml` | `AuthRepository`, `ProductRepository`, `CatalogRepository`, `OrderRepository`, `ProfileRepository`, `AdminRepository` | `lib/features/auth/data/auth_repository.dart`<br>`lib/features/product/data/product_repository.dart`<br>`lib/features/order/data/order_repository.dart`<br>`lib/features/catalog/data/catalog_repository.dart` | Interface abstract class dan implementasi konkrit `Supabase...Repository`. |
| **Sequence Diagram** | `04-sequence-authentication.puml` | Token Exchange Google Sign-In | `lib/features/auth/data/auth_repository.dart` | Panggilan berurutan: `GoogleSignIn.signIn()` $\rightarrow$ `authentication` $\rightarrow$ `signInWithIdToken()`. |
| **Sequence Diagram** | `04-sequence-main-feature.puml` | Pembuatan Pesanan In-App | `lib/features/order/presentation/widgets/order_confirmation_sheet.dart`<br>`lib/features/order/providers/order_provider.dart`<br>`lib/features/order/data/order_repository.dart` | Alur pemicuan dari `createOrder` $\rightarrow$ Notifier $\rightarrow$ Insert DB $\rightarrow$ `ref.invalidateSelf()`. |
| **State Machine** | `05-state-machine.puml` | Status Pesanan: pending $\rightarrow$ confirmed / rejected / cancelled $\rightarrow$ completed | `lib/features/order/models/order.dart`<br>`lib/core/constants/app_constants.dart` | Getters `isPending`, `isConfirmed`, `isCompleted`, `canBeConfirmedBySeller`. |
| **State Machine** | `05-state-machine.puml` | Status Produk & Moderasi: pending $\rightarrow$ approved / rejected $\rightarrow$ sold | `lib/features/catalog/models/product.dart`<br>`lib/features/admin/data/admin_repository.dart` | Method `approveProduct`, `rejectProduct`, getter `isAvailable`, `isSold`. |
| **Component Diagram** | `06-component-diagram.puml` | Lapisan UI, State, Data, dan Supabase Cloud | Seluruh folder `lib/features/*/` dan `lib/core/` | Pemisahan Presentation, Riverpod Providers, Data Repositories, dan Core. |
| **Package Diagram** | `07-package-diagram.puml` | Struktur direktori `lib/core` dan `lib/features` | Struktur folder riil di sistem file | Direktori `core/` dan 8 modul fitur di `features/`. |
| **Deployment Diagram** | `08-deployment-diagram.puml` | Android Device $\leftrightarrow$ Supabase Cloud Edge / PostgreSQL | `android/app/build.gradle.kts`<br>`lib/core/config/supabase_config.dart` | URL endpoint `https://jgstolvsgjriamhffazx.supabase.co`, TLS 1.3 HTTPS. |
| **Object Diagram** | `09-object-diagram.puml` | Instansiasi `ProductImage`, `Order`, `Product`, `UserProfile` | `test/unit/models_test.dart`<br>`test/unit/order_marketplace_test.dart` | Data uji unit test resmi Loopin. |
| **System Architecture** | `10-system-architecture.mmd` | End-to-End Client & Backend Architecture | `lib/main.dart`<br>`lib/app.dart`<br>`lib/core/config/supabase_config.dart` | `ProviderScope`, `MaterialApp.router`, Supabase SDK Client. |
| **Entity-Relationship** | `12-entity-relationship-diagram.mmd` | Relasi tabel `profiles`, `products`, `orders`, `categories`, `seller_contacts` | `docs/DATABASE_SETUP.md`<br>Implementasi query di seluruh repository | Foreign keys relasional dan skema tabel Supabase. |

---

## 2. Integritas Data

Semua diagram yang dihasilkan di direktori `docs/uml/` adalah hasil reverse engineering murni terhadap kode Loopin yang sedang berjalan, tanpa ada manipulasi atau asumsi fiktif.
