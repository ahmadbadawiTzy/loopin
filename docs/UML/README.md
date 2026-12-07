# Loopin · UML dan ERD AS-IS

Diagram ini mendokumentasikan Flutter Loopin `1.0.1+2` pada commit `e28b9a0`, migration hingga `20261207070000`, dan metadata read-only Supabase Loopin Dev yang diperiksa pada 7 Desember 2026. Gunakan [PRD](../PRD.md) untuk kriteria produk dan [BRD](../BRD.md) untuk proses bisnis.

## Indeks diagram

| Jenis | Diagram | PNG | SVG | Sumber |
| --- | --- | --- | --- | --- |
| Use Case | Customer, Seller, dan Admin | [PNG](UseCase/use_case.png) | [SVG](UseCase/use_case.svg) | [PlantUML](UseCase/use_case.puml) |
| Class | Model katalog dan transaksi | [PNG](Class/class_diagram.png) | [SVG](Class/class_diagram.svg) | [PlantUML](Class/class_diagram.puml) |
| Class | Model chat, notifikasi, dan moderasi | [PNG](Class/interaction_models.png) | [SVG](Class/interaction_models.svg) | [PlantUML](Class/interaction_models.puml) |
| Sequence | Autentikasi dan pemulihan sandi | [PNG](Sequence/authentication.png) | [SVG](Sequence/authentication.svg) | [PlantUML](Sequence/authentication.puml) |
| Sequence | Checkout | [PNG](Sequence/checkout.png) | [SVG](Sequence/checkout.svg) | [PlantUML](Sequence/checkout.puml) |
| Sequence | Pengajuan dan verifikasi pembayaran | [PNG](Sequence/payment_verification.png) | [SVG](Sequence/payment_verification.svg) | [PlantUML](Sequence/payment_verification.puml) |
| Sequence | Chat realtime | [PNG](Sequence/realtime_chat.png) | [SVG](Sequence/realtime_chat.svg) | [PlantUML](Sequence/realtime_chat.puml) |
| Sequence | Notifikasi in-app | [PNG](Sequence/notification.png) | [SVG](Sequence/notification.svg) | [PlantUML](Sequence/notification.puml) |
| Activity | Pembelian produk | [PNG](Activity/purchase_flow.png) | [SVG](Activity/purchase_flow.svg) | [PlantUML](Activity/purchase_flow.puml) |
| Activity | Penjualan dan pesanan masuk | [PNG](Activity/seller_order_flow.png) | [SVG](Activity/seller_order_flow.svg) | [PlantUML](Activity/seller_order_flow.puml) |
| Activity | Verifikasi pembayaran | [PNG](Activity/payment_flow.png) | [SVG](Activity/payment_flow.svg) | [PlantUML](Activity/payment_flow.puml) |
| Activity | Administrasi | [PNG](Activity/admin_flow.png) | [SVG](Activity/admin_flow.svg) | [PlantUML](Activity/admin_flow.puml) |
| Component | Modul Flutter dan layanan Supabase | [PNG](Component/component_diagram.png) | [SVG](Component/component_diagram.svg) | [PlantUML](Component/component_diagram.puml) |
| Deployment | Android dan Supabase | [PNG](Deployment/deployment_diagram.png) | [SVG](Deployment/deployment_diagram.svg) | [PlantUML](Deployment/deployment_diagram.puml) |
| ERD | Katalog, keranjang, dan checkout | [PNG](ERD/database_erd.png) | [SVG](ERD/database_erd.svg) | [PlantUML](ERD/database_erd.puml) |
| ERD | Akun, profil penjual, dan favorit | [PNG](ERD/accounts_catalog_erd.png) | [SVG](ERD/accounts_catalog_erd.svg) | [PlantUML](ERD/accounts_catalog_erd.puml) |
| ERD | Metode dan bukti pembayaran | [PNG](ERD/payments_erd.png) | [SVG](ERD/payments_erd.svg) | [PlantUML](ERD/payments_erd.puml) |
| ERD | Pengiriman dan penyelesaian pesanan | [PNG](ERD/fulfillment_erd.png) | [SVG](ERD/fulfillment_erd.svg) | [PlantUML](ERD/fulfillment_erd.puml) |
| ERD | Percakapan, notifikasi, dan moderasi | [PNG](ERD/moderation_chat_erd.png) | [SVG](ERD/moderation_chat_erd.svg) | [PlantUML](ERD/moderation_chat_erd.puml) |
| ERD | Wallet dan payout historis | [PNG](ERD/legacy_wallet_erd.png) | [SVG](ERD/legacy_wallet_erd.svg) | [PlantUML](ERD/legacy_wallet_erd.puml) |

## Cara membaca diagram

- **UML 2.x.** Use Case menunjukkan asosiasi aktor dengan fungsi yang tersedia. Class menampilkan properti, operasi, asosiasi koleksi `Product.images`, serta dependensi model dan repository. Sequence merinci interaksi dan kondisi. Activity menunjukkan keputusan dan aliran kegiatan. Component dan Deployment menggambarkan dependensi aplikasi dan koneksi antarlingkungan.
- **ERD.** Enam panel saling melengkapi. Cakupannya mencakup 28 tabel `public` dan `auth.users` sebagai target FK. Tabel berlabel «referensi» muncul kembali untuk menunjukkan tujuan FK lintas panel. Atribut nonkunci dipilih sesuai topik. `PK` menandai primary key, `FK` foreign key, `UQ` uniqueness, dan `?` kolom nullable. Notasi crow’s foot memakai lingkaran untuk minimum nol, garis untuk satu, dan kaki gagak untuk banyak. Edge dengan beberapa nama FK mewakili constraint terpisah dengan pasangan tabel dan kardinalitas yang sama.
- **Pemisahan antar mekanisme.** `public_profiles` adalah view proyeksi profil publik. `checkout_group_id` mengelompokkan checkout tanpa tabel khusus. `notifications.reference_type/reference_id` dan `admin_logs.target_type/target_id` menyimpan referensi aplikasi. Path bukti dan gambar menunjuk objek Storage melalui kode. ERD memberi garis relasi pada FK yang tercatat di database.
- **Perbedaan antara proses dan skema.** Checkout aktif membuat satu order dan satu payment per produk unik. Secara struktural, `payments.order_id` nullable dan tidak unik. Tabel `seller_wallets`, `wallet_transactions`, dan `payout_requests` tercatat pada skema Dev. Migration pembayaran manual menghapus RPC gateway dan payout lama.
- **Batas observasi.** Diagram deployment memetakan layanan logis. Region, topologi fisik, dan konfigurasi produksi tidak diperiksa. Publication Dev untuk skema `public` memuat `categories`, `conversations`, `messages`, `notifications`, `orders`, `products`, dan `profiles`. Diagram komunikasi realtime berfokus pada langganan chat dan notifikasi yang dipakai Flutter.

## Jejak audit

| Area | Implementasi atau kontrak yang diperiksa |
| --- | --- |
| Autentikasi, profil, dan izin | [AuthRepository](../../lib/features/auth/data/auth_repository.dart), [GoRouter](../../lib/core/router/app_router.dart), [AdminShell](../../lib/features/admin/presentation/widgets/admin_shell.dart), [kebijakan Auth dan Storage](../../supabase/migrations/20261201010000_harden_rls_and_storage.sql), [Edge Function penghapusan akun](../../supabase/functions/delete-account/index.ts) |
| Katalog, penjualan, dan keranjang | [Katalog](../../lib/features/catalog/data/catalog_repository.dart), [produk](../../lib/features/product/data/product_repository.dart), [favorit](../../lib/features/wishlist/wishlist_provider.dart), [keranjang](../../lib/features/cart/data/cart_repository.dart), [seller](../../lib/features/seller/data/seller_repository.dart) |
| Checkout, pembayaran, pengiriman, dan sengketa | [OrderRepository](../../lib/features/order/data/order_repository.dart), [model order](../../lib/features/order/models/order.dart), [migration manual payment](../../supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql), [kontrak transaksi terkini](../../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) |
| Chat, notifikasi, dan moderasi | [ChatAndNotificationRepository](../../lib/features/chat/data/chat_repository.dart), [notifikasi](../../lib/features/chat/presentation/notifications_page.dart), [migration Realtime](../../supabase/migrations/20261207070000_realtime_notifications_and_chat.sql), [AdminRepository](../../lib/features/admin/data/admin_repository.dart), [RPC administrasi](../../supabase/migrations/20261207040000_atomic_admin_actions.sql), [penyelarasan policy](../../supabase/migrations/20261207050000_hosted_policy_alignment.sql) |
| Skema dan deployment | [Migration SQL](../../supabase/migrations), [fixture baseline](../../supabase/tests/fixtures/marketplace_baseline.sql), [konfigurasi SDK](../../lib/core/config/supabase_config.dart), [manifest Android](../../android/app/src/main/AndroidManifest.xml). Metadata live Dev melengkapi constraint tabel dasar yang hanya direpresentasikan sebagian oleh fixture. |

## Regenerasi diagram

Gunakan PlantUML 1.2025.4 dengan Java dan font SansSerif. Tata letak menggunakan Smetana. Jalankan perintah berikut dari root repository. PNG dirender dengan pengaturan skala 192 DPI. SVG menyimpan bentuk dan teks vektor yang dapat diperbesar.

```sh
java -DPLANTUML_LIMIT_SIZE=12000 -Djava.awt.headless=true -jar /path/to/plantuml.jar -failfast2 -charset UTF-8 -tsvg docs/UML/*/*.puml
java -DPLANTUML_LIMIT_SIZE=12000 -Djava.awt.headless=true -jar /path/to/plantuml.jar -failfast2 -charset UTF-8 -tpng docs/UML/*/*.puml
```

Setiap file `.puml` memakai [tema visual bersama](style.iuml). Saat memperbarui ERD, bandingkan nama, nullable, PK, FK, dan indeks unik dengan metadata lingkungan yang dijadikan baseline.
