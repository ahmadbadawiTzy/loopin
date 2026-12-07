# Loopin Phase 0 & Manual Payment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans or superpowers:test-driven-development to implement this plan task-by-task.

**Goal:** Mengganti payment gateway eksternal dengan sistem Manual Payment with Payment Proof (Seller Payment Methods, Multi-Seller Sub-Order Payments, Buyer Proof Upload, Seller Verification), memperbaiki seluruh temuan P0 dan P1 audit, serta memverifikasi dengan unit/widget tests dan SQL checks.

**Architecture:** Arsitektur modular berbasis tabel `seller_payment_methods`, `payment_proofs`, `order_items`, `payments`, dan `orders` dengan snapshot metode pembayaran saat checkout. Seluruh transisi status divalidasi oleh PostgreSQL `SECURITY DEFINER` RPCs yang atomik dan idempoten, dengan bukti pembayaran tersimpan di private Storage bucket `payment-proofs`.

**Tech Stack:** Flutter, Dart, Riverpod, GoRouter, Supabase PostgreSQL (PL/pgSQL RPC + RLS + Storage), `flutter_test`.

---

## Global Constraints
- Tidak menggunakan payment gateway eksternal (Midtrans, Xendit, DOKU).
- Tidak mengubah skema secara destruktif (pertahankan data & fitur lama yang tidak terkait).
- Multi-seller checkout menghasilkan 1 sub-order, 1 payment, dan 1 metode pembayaran per penjual.
- Bukti pembayaran & data rekening disimpan secara privat (private storage + RLS).

---

## Task List

- [ ] **Task 1: TDD Tests untuk Model, State Machine, dan P1 Bug Fixes**
  - Tambah unit test untuk `SellerPaymentMethod`, `PaymentProof`, status pesanan baru (`payment_verification`, `payment_rejected`, `payment_expired`, `refund_pending`, `refunded`), `AppBadge` status C2C, dan `CartRepository` null-product safety.
  - Jalankan `flutter test` untuk memastikan test gagal terlebih dahulu (RED).
- [ ] **Task 2: SQL Migration (`20261207020000_manual_payment_and_phase0_fixes.sql`)**
  - Buat tabel `seller_payment_methods`, `payment_proofs`, `order_items`.
  - Perbarui kolom & constraint `orders` dan `payments`, buat private bucket `payment-proofs` & `seller-qris` + RLS policies.
  - Perbaiki 7 FK ke `profiles(id)` dengan `ON DELETE SET NULL`, `REVOKE anon` pada `create_marketplace_order` & `update_order_status`.
  - Implementasikan/perbarui RPC: `checkout_cart_or_items`, `buyer_select_payment_method`, `buyer_submit_payment_proof`, `seller_verify_payment`, `buyer_cancel_pending_order`, `expire_overdue_manual_payments`, `auto_complete_delivered_orders`, `admin_resolve_dispute`, `mark_order_delivered`, `seller_submit_shipment`, `buyer_confirm_delivery`.
- [ ] **Task 3: Perbaikan Edge Functions (`delete-account`, hapus ketergantungan gateway)**
  - Update filter status final di `supabase/functions/delete-account/index.ts`.
  - Ubah `create-payment` dan `payment-webhook` menjadi `410 Gone` (non-aktif / digantikan manual payment) agar tidak ada integrasi gateway aktif yang memicu kesalahan.
- [ ] **Task 4: Seller Payment Methods Feature (Data + UI)**
  - Buat `lib/features/seller/models/seller_payment_method.dart`, perbarui `SellerRepository` & provider untuk CRUD metode pembayaran & upload gambar QRIS.
  - Buat halaman `SellerPaymentMethodsPage` dan daftarkan di `AppRoutes` & `AppRouter`, serta tautkan dari `ProfilePage` / `SellerSetupPage`.
- [ ] **Task 5: Buyer Manual Payment, Multi-Seller Checkout & Proof Upload**
  - Perbarui `AppConstants`, `Order` model, `OrderRepository`, dan `CheckoutPage` (tampilkan per-seller sub-order & metode pembayaran).
  - Refactor `PaymentPage` menjadi halaman Manual Payment (detail instruksi QRIS/Rekening per sub-order, pilih metode pembayaran, upload bukti transfer + nominal + waktu + catatan, preview bukti & upload ulang jika `payment_rejected`).
- [ ] **Task 6: Seller Payment Verification & Perbaikan P0/P1 UI Lainnya**
  - Buat `SellerPaymentVerificationPage` (daftar `payment_verification`, lihat signed URL bukti, Konfirmasi Pembayaran -> `paid`, Tolak Bukti dengan alasan -> `payment_rejected`).
  - Perbarui `OrderDetailPage` (hapus aksi `mark_order_delivered` untuk seller, tambah tombol batal untuk `pending_payment`/`payment_rejected`, perbaiki label metode bayar), `SellerShipmentPage` (inisialisasi kurir dari `order.courier`), `AppBadge` (semua status C2C).
  - Perbaiki bug P1 lain: `AdminRepository.saveCategory` (`slug`), `CartRepository` null-safety, `ForgotPasswordPage` & `ReportProvider` false-success, `AuthRepository` (`account_status`), `MyProductsPage` error handling, serta monitoring pembayaran di Admin.
- [ ] **Task 7: Verifikasi Menyeluruh & Laporan Akhir**
  - Jalankan `dart analyze lib test` dan `flutter test --reporter compact` (GREEN).
  - Validasi SQL migration & RLS, lalu tulis `docs/audit/LOOPIN_PHASE_0_IMPLEMENTATION.md`.
