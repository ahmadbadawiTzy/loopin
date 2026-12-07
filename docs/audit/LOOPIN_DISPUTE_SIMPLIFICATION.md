# LOOPIN — DISPUTE & REPORT SIMPLIFICATION REPORT

Tanggal: 7 Desember 2026  
Scope: Penyederhanaan sistem laporan (`reports`), sengketa transaksi (`order_disputes`), pencatatan bukti pengembalian dana manual, dan penyatuan panel Admin.

---

## 1. Ringkasan Penyederhanaan

Sistem perlindungan transaksi tetap dipertahankan tanpa kompleksitas escrow/wallet/payout maupun asumsi refund otomatis:

1. **`reports` (Laporan Konten & Akun):** Tetap menangani pelaporan produk, akun, dan perilaku pengguna melalui `ReportPage` dan tab `Laporan` pada `AdminReportsPage`.
2. **`order_disputes` (Sengketa Transaksi):** Khusus menangani kendala pesanan aktif yang sudah dibayar (`processing` / `shipped`, serta alias historis `paid` / `delivered`) langsung dari `OrderDetailPage`.
3. **Penyatuan Panel Admin:** Penanganan laporan dan sengketa disatukan dalam satu area menu `Laporan & Sengketa` (`AdminReportsPage` dengan 2 tab: `Laporan` & `Sengketa Transaksi`) pada `AdminShell`.
4. **Perlindungan Auto-Complete:** Fungsi SQL `auto_complete_delivered_orders()` tetap memeriksa `not exists` pada `order_disputes` berstatus aktif (`open` / `under_review`) sehingga pesanan bersengketa tidak diselesaikan otomatis.
5. **Pencatatan Pengembalian Dana Manual (Anti-Asumsi Refund Otomatis):**
   - Keputusan pembatalan transaksi via sengketa (`admin_resolve_dispute`) **tidak lagi** mengubah `payments.status = 'refunded'` secara sepihak seolah-olah dana telah kembali.
   - Jika transaksi yang dibatalkan sudah dibayar, sistem menandai `order_disputes.manual_refund_status = 'pending'`.
   - Penjual (atau Admin) mengunggah foto bukti transfer pengembalian dana manual ke bucket privat `evidence` melalui RPC `record_manual_refund_confirmation(p_dispute_id, p_proof_path, p_note)` agar status menjadi `'confirmed'` lengkap dengan catatan dan foto bukti yang dapat ditinjau pembeli maupun Admin.

---

## 2. Perubahan Database (`supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql`)

> **Catatan:** File migration ini diperbarui secara lokal dan siap ditinjau sebelum diterapkan ke database remote.

- **Kolom Baru pada `public.order_disputes`:**
  - `manual_refund_status text not null default 'none' check (manual_refund_status in ('none', 'pending', 'confirmed'))`
  - `manual_refund_proof_path text`
  - `manual_refund_note text`
  - `manual_refund_confirmed_at timestamptz`
  - `manual_refund_confirmed_by uuid references public.profiles(id) on delete set null`
- **Constraint Status `order_disputes`:** Mendukung `'open'`, `'under_review'`, `'resolved_refund'`, `'resolved_release'`, `'resolved_cancelled'`, `'resolved_completed'`, `'rejected'`.
- **RPC `public.admin_resolve_dispute(p_dispute_id, p_decision, p_note)`:**
  - Menghapus update otomatis `payments.status = 'refunded'`.
  - Mengecek apakah order sudah dibayar (`paid_at is not null` atau ada row `payments` berstatus `'verified'`); jika ya dan keputusan membatalkan transaksi, mengisi `manual_refund_status = 'pending'`.
  - Memulihkan produk (`available` bila belum dikirim, `hidden` bila sudah dikirim) dan mencatat timeline + `admin_logs`.
- **RPC `public.buyer_open_dispute(...)`:**
  - Membersihkan teks notifikasi dari kalimat escrow (`Dana ditahan...` → `Transaksi ditahan dari penyelesaian otomatis hingga ditinjau.`).
- **RPC Baru `public.record_manual_refund_confirmation(p_dispute_id, p_proof_path, p_note)`:**
  - Hanya mengizinkan penjual terkait atau admin aktif (`is_active_admin()`).
  - Mewajibkan `p_proof_path` (bukti transfer di bucket `evidence`) dan sengketa berstatus dibatalkan (`resolved_refund` / `resolved_cancelled`).
  - Memperbarui `manual_refund_status = 'confirmed'`, mencatat `order_timeline`, mengirim notifikasi ke pembeli, serta menulis `admin_logs` bila dicatat oleh admin.

---

## 3. Perubahan Aplikasi Flutter

- **Models & Repositories:**
  - `lib/features/admin/models/admin_dispute.dart`: Menambahkan `manualRefundStatus`, `manualRefundProofPath`, `manualRefundNote`, `manualRefundConfirmedAt`, serta getter `isCancelledDecision`, `needsManualRefund`, dan `isManualRefundConfirmed` pada `AdminDispute`, plus `manualRefundStatus` / `manualRefundProofUrl` / `manualRefundNote` pada `AdminOrderEvidence`.
  - `lib/features/order/data/order_repository.dart`: Memperbarui `OrderDisputeInfo` dengan field & getter manual refund yang sama, membaca `manual_refund_*` + signed URL di `getOrderDispute()`, serta menambahkan `recordManualRefundConfirmation()`.
  - `lib/features/admin/data/admin_repository.dart`: Memperbarui `getOrderEvidenceForAdmin()` untuk mengambil `manual_refund_status`, `manual_refund_note`, dan signed URL `manual_refund_proof_path`.
- **UI Pembeli, Penjual, & Admin:**
  - `lib/features/order/presentation/order_detail_page.dart`:
    - Memperbaiki `_showDisputeDialog` dengan validasi `Form` (`minimal 5 karakter`) serta `dispose()` controller.
    - Menampilkan foto bukti sengketa (`evidenceSignedUrls`), status jujur pengembalian dana manual, foto bukti transfer pengembalian dana manual, dan tombol **"Catat Bukti Pengembalian Dana"** khusus penjual saat `dispute.needsManualRefund` bernilai `true`.
  - `lib/features/admin/presentation/admin_reports_page.dart`:
    - Menampilkan badge status `TERBUKA` / `DIBATALKAN` / `SELESAI`, indikator status pengembalian dana manual pada kartu sengketa, serta bagian **Pengembalian Dana Manual** (status + catatan + foto bukti transfer) pada sheet **Tinjau Bukti**.

---

## 4. Verifikasi

Seluruh pemeriksaan dijalankan setelah perubahan kode & SQL migration terakhir:

1. **Audit Konsistensi Migration SQL (`grep -rnE "payments.*refunded|Dana ditahan|seller_wallets|wallet_transactions|payout_requests" supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql`):**
   - Tidak ada mutasi otomatis `payments.status = 'refunded'`, tidak ada teks `Dana ditahan`, dan tidak ada mutasi `seller_wallets` / `wallet_transactions` (hanya menjaga constraint FK `on delete set null` pada `payout_requests_processed_by_fkey`).
2. **Formatting (`dart format lib test`):**
   - `Formatted 121 files (2 changed) in 1.25 seconds.` (exit code `0`).
3. **Static Analysis (`dart analyze lib test`):**
   - `0` error dan `0` warning (exit code `0`; `89 issues found.` seluruhnya berlevel `info` seperti `deprecated_member_use` untuk `package:flutter/material.dart`).
4. **Automated Test Suite (`flutter test --reporter compact`):**
   - `86/86` unit & widget test lulus (`All tests passed!`, exit code `0`), termasuk unit test baru di `test/unit/manual_payment_test.dart` (`AdminDispute tracks pending vs confirmed manual refund transfer proof`) dan assertion di `test/widget/admin_separation_test.dart` (`DIBATALKAN` + `Pengembalian Dana Manual: Menunggu bukti transfer dari penjual.`).
