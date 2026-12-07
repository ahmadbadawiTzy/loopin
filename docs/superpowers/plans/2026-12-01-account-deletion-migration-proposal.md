# Proposal Migration & Kebijakan Retensi Penghapusan Akun Permanen Loopin

**Status:** MENUNGGU PERSETUJUAN PENGGUNA (BELUM DITERAPKAN)  
**Tanggal:** 1 Desember 2026  
**Referensi Kebijakan:** [Google Play Account Deletion](https://support.google.com/googleplay/android-developer/answer/13327111)

> **Catatan Penting:** Dokumen ini adalah proposal teknis dan kebijakan retensi. Belum ada migration destruktif yang dibuat atau dijalankan pada database Supabase development maupun production.

---

## 1. Analisis Relasi Tabel & Dampak Penghapusan

Berdasarkan audit skema dan kode repository Loopin:

| Tabel / Bucket | Relasi & Foreign Key Saat Ini | Dampak Jika Akun Dihapus | Usulan Penanganan |
|---|---|---|---|
| `auth.users` | Induk identitas autentikasi Supabase | Wajib dihapus paling akhir via Supabase Auth Admin API setelah preflight & cleanup DB/Storage sukses | Dihapus permanen melalui Edge Function terautentikasi |
| `public.profiles` | `id` merujuk `auth.users(id)` | Menyimpan `full_name`, `email`, `city`, `avatar_url`, `role`, `account_status`, `status_reason` | Dihapus / dianonimkan saat akun memenuhi syarat penghapusan |
| `public.seller_contacts` | `seller_id` / `user_id` milik penjual | Menyimpan nomor WhatsApp penjual | Dihapus permanen bersama akun |
| `public.products` | `seller_id` merujuk profil/user; direferensikan oleh `orders` (`RESTRICT`) dan `product_images` | Terblokir oleh FK `orders` jika ada riwayat pesanan | Sembunyikan segera saat request diterima; hapus listing tanpa pesanan, atau lepas/anonimkan `seller_id` pada listing yang terikat riwayat order |
| `public.product_images` | `product_id` merujuk `products(id)` | Metadata gambar dan `storage_path` | Dihapus bersama listing & file Storage terkait |
| `public.wishlist_items` | `user_id -> auth.users(id) ON DELETE CASCADE`, `product_id -> products(id) ON DELETE CASCADE` | Terhapus otomatis oleh cascade | Dihapus permanen saat permintaan penghapusan diproses |
| `public.orders` | Memiliki `buyer_id`, `seller_id`, `product_id` (NOT NULL, FK `RESTRICT`) | Memblokir penghapusan `profiles` dan `products` | Ubah FK ke `ON DELETE SET NULL` dengan kolom nullable atau pertahankan snapshot minimum (`order_code`, `product_title_snapshot`, `price_snapshot`, `status`, `created_at`) tanpa PII |
| `public.reports` | `reporter_id`, `reported_user_id`, `product_id`, `resolved_by` | Laporan penyalahgunaan & moderasi | Anonimkan referensi pengguna setelah periode retensi atau pertahankan ID laporan terpseudonim untuk audit moderasi |
| `public.admin_logs` | `admin_id`, `target_id` | Jejak audit tindakan admin | Pertahankan log terpseudonim tanpa PII pribadi sesuai periode retensi audit |
| Storage `avatars` & `products` | Folder per `uid` (`<uid>/<file>.jpg`) | File biner foto profil & foto produk | Hapus semua objek di prefix `<uid>/` melalui Storage Admin API sebelum menghapus `auth.users` |

---

## 2. Tabel Baru yang Diusulkan (Aditif)

1. **`public.account_deletion_requests`**
   - Kolom: `id`, `user_id`, `status` (`requested`, `blocked_by_dispute`, `processing`, `storage_cleaned`, `completed`, `failed`), `reauthenticated_at`, `requested_at`, `eligible_after`, `completed_at`, `last_error`, `retry_count`.
   - Fungsi: Menjadi penanda status terpisah dari `profiles.account_status` agar pengguna yang masih memiliki pesanan aktif tetap bisa login terbatas untuk menyelesaikan pesanan yang berjalan, sementara pembuatan listing/order baru ditahan.
2. **`public.dispute_holds`**
   - Kolom: `id`, `order_id`, `user_id`, `reason`, `opened_by`, `opened_at`, `resolved_at`, `resolution_note`.
   - Fungsi: Mencatat penahanan legal/sengketa secara eksplisit oleh petugas (bukan menebak dari status order). Akun dengan `resolved_at IS NULL` menunda penghapusan permanen sampai sengketa selesai.

---

## 3. Matriks Data: Dihapus vs Dianonimkan vs Dipertahankan

| Kategori Data | Tindakan | Alasan & Dasar Retensi | Pihak yang Boleh Mengakses | Durasi Retensi (Perlu Pengesahan Operator) |
|---|---|---|---|---|
| Foto profil (`avatars/`), nomor WhatsApp (`seller_contacts`), kota domisili, wishlist | **Dihapus permanen** | Tidak lagi diperlukan setelah akun ditutup | Tidak ada (dihapus) | Segera / maks. 30 hari setelah memenuhi syarat |
| Listing aktif tanpa pesanan & foto produknya (`products/`) | **Dihapus permanen** | Menghentikan penayangan konten pengguna yang keluar | Tidak ada (dihapus) | Disembunyikan seketika, dihapus setelah masa tunggu / tanpa sengketa |
| Snapshot transaksi (`orders`: nilai, tanggal, status, judul produk) | **Dianonimkan / Pseudonim** | Akuntabilitas transaksi & penyelesaian sengketa | Pihak lawan transaksi (terbatas pada order terkait) & admin berwenang | **Usulan: maks. 5 tahun** *(butuh pengesahan operator & dasar hukum)* |
| Laporan penyalahgunaan & moderasi (`reports`) | **Dianonimkan** | Pencegahan abuse berulang & kepatuhan UGC | Admin / tim moderasi | **Usulan: maks. 2 tahun** *(butuh pengesahan operator)* |
| Log keamanan & audit (`admin_logs`, `account_deletion_requests`) | **Dipertahankan terpseudonim** | Audit keamanan & pembuktian pemrosesan penghapusan | Admin / sistem internal | **Usulan: maks. 1 tahun** *(butuh pengesahan operator)* |
| Backup database terenkripsi | **Siklus rotasi** | Pemulihan bencana sistem | Infrastruktur database | **Usulan: maks. 90 hari** *(sesuai paket/konfigurasi Supabase)* |

---

## 4. Mekanisme Retry, Reautentikasi & Pemulihan Partial Failure

1. **Verifikasi Identitas & JWT**: Edge Function hanya menerima JWT pengguna dari `Authorization: Bearer <token>`, memvalidasi `auth.getUser()`, dan **tidak pernah** menerima `user_id` dari body request client.
2. **Reautentikasi**: Wajib login ulang (password untuk email/password, atau fresh Google ID token) dalam jendela waktu singkat sebelum membuat permintaan hapus permanen.
3. **Idempotency & Locking**: Satu `user_id` hanya boleh memiliki satu request aktif (`requested`/`processing`/`failed`). Retry memanggil job yang sama berdasarkan tahap terakhir yang belum selesai.
4. **Urutan Eksekusi Aman**:
   - Tahap 1 (`preflight`): Cek `dispute_holds` terbuka. Jika ada, status menjadi `blocked_by_dispute`.
   - Tahap 2 (`hide_and_freeze`): Tandai request aktif, sembunyikan listing publik, blokir pembuatan listing/order baru.
   - Tahap 3 (`storage_cleanup`): List & hapus objek Storage di `avatars/<uid>/` dan `products/<uid>/` via API. Jika gagal sebagian, catat `last_error` dan status `failed` agar worker bisa mengulang tanpa kehilangan jejak.
   - Tahap 4 (`db_cleanup`): Jalankan transaksi SQL untuk menghapus `wishlist_items`, `seller_contacts`, listing tanpa order, menganonimkan `orders`/`reports`, dan menghapus baris `profiles`.
   - Tahap 5 (`auth_delete`): Panggil `supabase.auth.admin.deleteUser(uid)`. Verifikasi token lama ditolak (`401`/`403`).

---

## 5. Keputusan yang Diperlukan dari Pengguna Sebelum Implementasi

1. Pengesahan durasi retensi final untuk: transaksi/sengketa (5 tahun?), moderasi/laporan (2 tahun?), log audit (1 tahun?).
2. Kebijakan terhadap pesanan berstatus *menunggu konfirmasi* saat pengguna meminta hapus akun: apakah diselesaikan/dibatalkan otomatis setelah X hari atau ditahan hingga konfirmasi.
3. Persetujuan untuk membuat dan menjalankan migration SQL pada project Supabase development (`jgstolvsgjriamhffazx`).
