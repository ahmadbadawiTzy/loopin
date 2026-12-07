# LOOPIN — FIX ROADMAP & IMPLEMENTATION PLAN

**Tanggal:** 7 Desember 2026  
**Prinsip Eksekusi:** Perbaikan dilakukan bertahap berdasarkan risiko finansial/keamanan (P0 -> P1 -> P2 -> P3), diakhiri verifikasi nyata (`dart analyze`, `flutter test`, uji RLS/RPC, dan sandbox payment test).

---

## Ringkasan Fase Perbaikan

| Fase | Fokus Utama | Estimasi Risiko | Prasyarat / Dependensi |
| :--- | :--- | :--- | :--- |
| **Fase 0 (P0)** | Deploy Edge Functions, Perbaikan Refund/Stok, Webhook Guard, Cabut Bypass `delivered` | **Kritis** | Akses CLI/MCP Supabase & API key sandbox gateway |
| **Fase 1 (P1)** | Integritas FK Hapus Akun, Auto-Expire/Auto-Complete, Sinkronisasi Migrasi, Perbaikan Bug Data Buyer/Seller/Admin | **Tinggi** | Fase 0 selesai |
| **Fase 2 (P2)** | Sinkronisasi `AppBadge` & UI C2C, Cleanup State/Provider, Manajemen Seller Admin, Edit Foto Produk | **Sedang** | Fase 1 selesai |
| **Fase 3 (P3)** | Optimasi Index & RLS Advisor, Cleanup Dead Code/Legacy, Integration & Concurrency Tests | **Rendah** | Fase 2 selesai |

---

## Fase 0 — Stabilisasi Kritis (P0)

### 0.1 Perbaikan SQL RPC Transaksi (`supabase/migrations/`)
- **Target:** `admin_resolve_dispute`, `mark_order_delivered`, `seller_submit_shipment`, `buyer_confirm_delivery`.
- **Aksi:**
  1. Pada `admin_resolve_dispute` (`resolved_refund`): kembalikan `products.status = 'available'` dan `stock_quantity = 1`; ubah `orders.status = 'refunded'`; perbaiki update `payments` agar mendukung refund per-order (tidak langsung menandai seluruh `checkout_group_id` sebagai `'refunded'` jika masih ada sub-order lain yang `paid`).
  2. Pada `mark_order_delivered`: hapus `v_order.seller_id = v_uid` dari kondisi izin; wajibkan `p_pod_path` untuk kurir/admin.
  3. Pada `seller_submit_shipment`: wajibkan status sebelumnya `processing` (atau catat `confirmed_at` otomatis jika diizinkan langsung dari `paid`).
- **Kriteria Keberhasilan:** Seller tidak bisa lagi menandai paket tiba; refund mengembalikan stok produk ke katalog dan tidak merusak status pembayaran seller lain.

### 0.2 Perbaikan & Deployment Edge Functions (`create-payment` & `payment-webhook`)
- **Target:** `supabase/functions/create-payment/index.ts`, `supabase/functions/payment-webhook/index.ts`.
- **Aksi:**
  1. Di `create-payment`: validasi `payment.status === 'pending'` dan `expires_at > now()`; kembalikan `payment_url` yang sudah tersimpan jika masih aktif; cek error hasil `adminClient.update()`.
  2. Di `payment-webhook`: untuk Xendit, hanya proses `PAID`/`SETTLED`/`EXPIRED`/`FAILED` (status `PENDING` kembalikan `200 OK` tanpa membatalkan order); validasi `gross_amount === payments.amount`.
  3. Deploy kedua Edge Function ke project Supabase `jgstolvsgjriamhffazx` beserta environment secrets gateway.
- **Kriteria Keberhasilan:** `list_edge_functions` menampilkan `create-payment`, `payment-webhook`, dan `delete-account` dalam status `ACTIVE`; pengujian sandbox pembayaran berjalan end-to-end.

---

## Fase 1 — Integritas Data & Alur Utama (P1)

### 1.1 Perbaikan Skema & Sinkronisasi Migrasi
- **Aksi:**
  1. Ubah 7 FK yang merujuk `public.profiles(id)` di `shipment_evidence`, `delivery_confirmations`, `order_disputes`, `order_timeline`, dan `payout_requests` menjadi `ON DELETE SET NULL`.
  2. Inisialisasi `seller_wallets` dengan `INSERT ... ON CONFLICT DO NOTHING` di `buyer_confirm_delivery` dan hilangkan `greatest(0, ...)`.
  3. Tambahkan validasi `profiles.account_status = 'active'` untuk `seller_id` di `checkout_cart_or_items`.
  4. Perbarui preflight `delete-account/index.ts` agar mengecualikan status `rejected` dan `refunded`.
  5. Sinkronkan riwayat migrasi Supabase (`supabase migration repair`).
- **Kriteria Keberhasilan:** User yang pernah bertransaksi selesai dapat menghapus akun dengan bersih; saldo seller tidak pernah silent-fail.

### 1.2 Pencegahan Pesanan & Dana Macet
- **Aksi:**
  1. Tambahkan aksi **Batalkan Pesanan** untuk buyer pada status `pending_payment` di [order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart) + RPC pembatalan yang melepas stok.
  2. Tambahkan scheduled job (`pg_cron` / Edge Function) untuk auto-expire order `pending_payment` yang melewati `payment_expires_at` dan auto-complete order `delivered` yang melewati `inspection_deadline_at`.

### 1.3 Perbaikan Bug Fungsional Kritis di Client
- **Aksi:**
  1. [seller_shipment_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/seller_shipment_page.dart): inisialisasi kurir dari `order.courier` (bukan hardcode `'JNE'`).
  2. [admin_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/admin/data/admin_repository.dart): kirim `slug` dan `updated_at` pada `saveCategory`, dan bungkus mutasi admin + `admin_logs` dalam RPC atomik.
  3. [cart_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/cart/data/cart_repository.dart): tangani `products == null` secara aman tanpa `TypeError`.
  4. [forgot_password_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/presentation/forgot_password_page.dart) & [report_provider.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/report/providers/report_provider.dart): perbaiki false-success dengan memeriksa `state.hasError` / rethrow error.
  5. [auth_repository.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/auth/data/auth_repository.dart): ganti `'is_banned': false` pada fallback profil ke `'account_status': 'active'`.
  6. [my_products_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/my_products/presentation/my_products_page.dart): tambahkan `try-catch` pada `_handleDelete` dan `_handleToggleSold`.

---

## Fase 2 — Sinkronisasi UI/UX, State & Role Separation (P2)

1. **UI Status & Label Transaksi:**
   - Tambahkan seluruh status C2C ke `AppBadge` ([app_badge.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/widgets/app_badge.dart)).
   - Perbaiki label pembayaran hardcoded COD dan tambahkan `try-catch` pada tombol `Bayar Sekarang` di [order_detail_page.dart](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/presentation/order_detail_page.dart).
   - Hapus penghapusan `cart_items` redundan di client pada `OrderRepository.checkoutItems`.
2. **Cleanup Storage Orphan Files:**
   - Tambahkan rollback `storage.remove(...)` di blok `catch` pada `AddProductPage`, `SellerShipmentPage`, dan dialog dispute.
3. **Perbaikan State & Navigasi:**
   - Pisahkan provider `AdminDashboardPage` dari filter `AdminProductsPage`; tambahkan chip `'order'` & `'payout'` di `AdminLogsPage`; tambahkan halaman/panel manajemen Seller di Admin.
   - Cek `authState.isLoading` di `AppRouter.redirect`; blokir role admin pada `_handleAddToCart` dan `_handleInAppChat` di `ProductDetailPage`.
   - Perbaiki `ChatRoomPage` agar tidak memanggil `_scrollToBottom()` di setiap `build()`, serta jadikan `conversationsProvider` & `notificationsProvider` realtime/autoDispose.
   - Perbaiki active filter chip kategori di `ExplorePage` (tampilkan nama kategori, bukan UUID) dan sinkronkan badge `WishlistLink` terhadap daftar penjual yang diblokir.
   - Tambahkan dukungan edit foto produk di `EditProductPage` dan perbaiki deteksi `isContentChanged`.

---

## Fase 3 — Hardening, Optimasi & Pengujian (P3)

1. **Database Security & Performance Advisors:**
   - Set `SET search_path = public, pg_temp` pada 5 fungsi trigger.
   - `REVOKE EXECUTE ... FROM anon` pada `create_marketplace_order` dan `update_order_status`.
   - Aktifkan `Leaked Password Protection` di Supabase Auth.
   - Tambahkan index pada 21 foreign key dan perbaiki 23 RLS policy menggunakan `(select auth.uid())`.
2. **Code Cleanup & Config:**
   - Migrasi `SupabaseConfig` ke `--dart-define` untuk pemisahan dev/staging/prod.
   - Perbarui copy `LegalPage` agar selaras dengan fitur hapus akun dan C2C marketplace.
   - Bersihkan dead code (`AppRoutes.register`, `OrderConfirmationSheet` legacy) dan ganti `ChangeNotifierProvider` legacy di `wishlist`.
3. **Automated Test Coverage:**
   - Unit & integration test untuk alur checkout, webhook idempotency, refund + restore stok, dispute, dan payout.
   - Target akhir: `dart analyze lib test` 0 error/warning dan seluruh unit/widget/integration tests lulus 100%.
