# LOOPIN — PHASE 0 IMPLEMENTATION REPORT (MANUAL PAYMENT & CRITICAL P0/P1 FIXES)

**Tanggal:** 7 Desember 2026  
**Referensi:** [LOOPIN_FULL_APPLICATION_AUDIT.md](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/docs/audit/LOOPIN_FULL_APPLICATION_AUDIT.md), [LOOPIN_TRANSACTION_FLOW.md](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/docs/audit/LOOPIN_TRANSACTION_FLOW.md), [LOOPIN_FIX_ROADMAP.md](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/docs/audit/LOOPIN_FIX_ROADMAP.md)

---

## 1. Ringkasan Temuan P0 & P1 yang Diperbaiki

| ID Audit | Masalah | Status & Lokasi Perbaikan |
| :--- | :--- | :--- |
| **AUD-P0-01** | Edge Functions `create-payment` & `payment-webhook` gateway eksternal belum ter-deploy & tidak sesuai bisnis tanpa gateway. | **Selesai:** Diganti arsitektur Manual Payment with Payment Proof; `create-payment` & `payment-webhook` dinonaktifkan (`410 Gone`); [payment_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/payment_page.dart) dibangun ulang untuk instruksi manual & upload bukti. |
| **AUD-P0-02** | Refund sengketa (`admin_resolve_dispute`) tidak mengembalikan stok & menandai seluruh `payments` grup checkout sebagai `refunded`. | **Selesai (SQL Migration):** Refund dibatasi per `order_id` (`where order_id = v_order.id`), status order diubah ke `refunded`, stok dikembalikan ke `available` jika belum dikirim (atau `hidden` jika sudah dikirim). |
| **AUD-P0-03** | Callback webhook Xendit memaksa status selain PAID/EXPIRED menjadi `failed`. | **Selesai:** Ketergantungan webhook eksternal dihilangkan sepenuhnya; pembayaran hanya menjadi `paid` setelah verifikasi manual penjual (`seller_verify_payment`). |
| **AUD-P0-04** | Double-create invoice & mutasi metode pembayaran lama. | **Selesai (SQL Migration):** Checkout multi-seller membuat 1 sub-order & 1 payment unik per penjual dengan `idempotency_key` serta menyimpan `payment_method_snapshot`. |
| **AUD-P0-05** | Seller dapat menandai pesanan `delivered` sendiri tanpa POD. | **Selesai:** Akses `seller_id` dicabut dari `mark_order_delivered` di SQL RPC, dan tombol `Tandai Paket Tiba di Tujuan` untuk seller dihapus dari [order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart). |
| **AUD-P1-01** | 7 FK ke `profiles(id)` tanpa `ON DELETE` memblokir hapus akun. | **Selesai (SQL Migration):** Diubah menjadi `ON DELETE SET NULL`. |
| **AUD-P1-02** | Pesanan `pending_payment` tidak punya tombol batal & auto-expire. | **Selesai:** Ditambahkan RPC `buyer_cancel_pending_order`, `expire_overdue_manual_payments`, serta tombol `Batalkan Pesanan` di `OrderDetailPage`. |
| **AUD-P1-03** | Dana macet jika buyer tidak konfirmasi terima setelah 2 hari. | **Selesai (SQL Migration):** Ditambahkan RPC `auto_complete_delivered_orders()` untuk dijadwalkan via cron. |
| **AUD-P1-04** | `buyer_confirm_delivery` silent-fail jika `seller_wallets` belum ada. | **Selesai (SQL Migration):** Ditambahkan `INSERT ... ON CONFLICT DO NOTHING` sebelum update wallet. |
| **AUD-P1-05** | `AdminRepository.saveCategory` tidak mengirim `slug` & `updated_at`. | **Selesai:** Diperbaiki di [admin_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/data/admin_repository.dart#L250-L260). |
| **AUD-P1-08** | False success pada Lupa Kata Sandi & Laporan Pelanggaran. | **Selesai:** Diperbaiki di [forgot_password_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/presentation/forgot_password_page.dart#L36-L52) dan [report_provider.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/report/providers/report_provider.dart#L20-L26). |
| **AUD-P1-09** | Crash `CartRepository` jika produk di keranjang terhapus (`null`). | **Selesai:** Diperbaiki di [cart_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/cart/data/cart_repository.dart#L65-L84). |
| **AUD-P1-10** | Fallback profil memakai `is_banned` alih-alih `account_status`. | **Selesai:** Diperbaiki di [auth_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/data/auth_repository.dart#L328-L330). |
| **AUD-P1-11** | `delete-account` memblokir status final `rejected`/`refunded`/`payment_expired`. | **Selesai:** Diperbaiki di [delete-account/index.ts](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/functions/delete-account/index.ts#L121). |
| **AUD-P1-12** | `SellerShipmentPage` hardcode `'JNE'` & `MyProductsPage` tanpa `try-catch`. | **Selesai:** Diperbaiki di [seller_shipment_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/seller_shipment_page.dart#L36-L45) dan [my_products_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/my_products/presentation/my_products_page.dart#L52-L103). |
| **AUD-P2-01/02/03** | `AppBadge` raw status C2C, label COD hardcoded, & redundant cart delete. | **Selesai:** Diperbaiki di [app_badge.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/app_badge.dart#L119-L185), `OrderDetailPage`, dan `OrderRepository.checkoutItems`. |

---

## 2. Arsitektur Pembayaran Manual

1. **Modular Seller Payment Methods:** Penjual mengelola metode pembayaran (`qris`, `bank_transfer`, `e_wallet`, `other`) di `seller_payment_methods` ([seller_payment_method.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/seller/models/seller_payment_method.dart)).
2. **Checkout Multi-Seller Per Sub-Order:** `checkout_cart_or_items` mengunci stok produk secara atomik dan membuat 1 sub-order (`orders`), 1 `order_items`, serta 1 `payments` terpisah per penjual, lengkap dengan `payment_method_snapshot`.
3. **Upload Bukti Pembayaran Privat:** Pembeli mengunggah bukti transfer (validasi format, <= 5 MB, nominal == `total_amount`, status `pending_payment` / `payment_rejected`, belum kedaluwarsa) ke bucket privat `payment-proofs` -> status order menjadi `payment_verification`.
4. **Verifikasi Penjual:** Penjual memeriksa bukti melalui signed URL di `SellerPaymentVerificationsPage`, lalu memilih **Konfirmasi Lunas** (`paid` + kredit `pending_balance`) atau **Tolak Bukti** dengan alasan wajib (`payment_rejected`, pembeli dapat unggah ulang).

---

## 3. Perubahan Database, RPC, RLS & Storage

Seluruh perubahan skema ditulis secara non-destruktif & idempoten pada [20261207020000_manual_payment_and_phase0_fixes.sql](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql):
- **Tabel baru:** `seller_payment_methods`, `order_items`, `payment_proofs`.
- **Kolom & Constraint:** Tambah `payment_method_id` & `payment_method_snapshot` di `orders` dan `payments`; perbarui constraint `orders.status` dan `payments.status` sesuai state machine.
- **RPC Baru / Diperbarui:** `checkout_cart_or_items`, `buyer_select_payment_method`, `buyer_submit_payment_proof`, `seller_verify_payment`, `buyer_cancel_pending_order`, `expire_overdue_manual_payments`, `auto_complete_delivered_orders`, `mark_order_delivered`, `buyer_confirm_delivery`, `admin_resolve_dispute`.
- **Private Storage Buckets:** `payment-proofs` (hanya buyer, seller terkait, dan admin aktif) & `seller-qris` (authenticated signed URL).

---

## 4. Perubahan UI Buyer, Seller & Admin

- **Seller:**
  - Halaman baru [seller_payment_methods_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/seller/presentation/seller_payment_methods_page.dart) (`/seller/payment-methods`).
  - Halaman baru [seller_payment_verifications_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/seller/presentation/seller_payment_verifications_page.dart) (`/seller/payment-verifications`).
  - Tautan ditambahkan di menu Mode Penjual pada [profile_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/profile/presentation/profile_page.dart#L626-L664) dan [app_router.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/router/app_router.dart#L294-L306).
- **Buyer:**
  - [payment_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/payment_page.dart) mendukung switcher sub-order multi-seller, pilihan metode pembayaran, salin rekening/tampil QRIS, upload bukti transfer, dan upload ulang jika ditolak.
  - [order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart) mendukung batal pesanan `pending_payment`/`payment_rejected` serta label metode pembayaran aktual.
- **Shared:** [app_badge.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/app_badge.dart) kini merender label Bahasa Indonesia untuk seluruh status C2C.

---

## 5. Hasil Testing & Verifikasi

- **TDD Unit & Widget Tests ([manual_payment_test.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/test/unit/manual_payment_test.dart)):**
  - Diverifikasi RED terlebih dahulu sebelum implementasi, lalu GREEN setelah implementasi.
- **`dart analyze lib test`:** **0 error, 0 warning** (hanya info `deprecated_member_use` bawaan Flutter 3.47+).
- **`flutter test --reporter compact`:** **82/82 tests passed (`All tests passed!`)**.

---

## 6. Status Migration & Item yang Belum Selesai

- **Migration Menunggu Persetujuan / Penerapan:**
  - `supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql` telah dibuat & direview di repository lokal, **belum** diterapkan ke remote Supabase `jgstolvsgjriamhffazx` agar dapat ditinjau terlebih dahulu sebelum mengubah skema production.
  - Edge Function `delete-account/index.ts` yang sudah diperbarui perlu di-deploy ulang ke remote Supabase setelah review.
- **Item Fase Lanjutan (P2/P3 di Roadmap):**
  - Penjadwalan cron (`pg_cron`) untuk memanggil `expire_overdue_manual_payments()` dan `auto_complete_delivered_orders()` secara periodik di Supabase.
  - Pemisahan UI manajemen Seller di Admin Console serta optimasi 21 unindexed FK & 23 `auth_rls_initplan` pada Fase 3.
