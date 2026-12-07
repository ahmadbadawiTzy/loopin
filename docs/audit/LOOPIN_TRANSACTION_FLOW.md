# LOOPIN — TRANSACTION FLOW & STATE LIFECYCLE ANALYSIS

**Tanggal:** 7 Desember 2026  
**Referensi Utama:** `supabase/migrations/20261207010000_c2c_marketplace_flow.sql`, `lib/features/order/*`, `supabase/functions/create-payment/index.ts`, `supabase/functions/payment-webhook/index.ts`.

---

## 1. Pemetaan Alur Pembelian & Penjualan (19 Langkah)

Tabel berikut membandingkan **alur transaksi ideal** dengan **implementasi aktual** di Loopin:

| No | Langkah | Aktor | Prasyarat & Validasi | Status Sebelum -> Sesudah | Kondisi Implementasi Aktual & Celah |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Penjual unggah produk | Seller (non-admin) | Login, punya `seller_contacts` (WA), 1–5 foto | `draft` -> `pending` -> `approved` (`available`) | **Berjalan**, namun belum mewajibkan `seller_profiles` & upload foto berisiko orphan file jika `createProduct` gagal. |
| 2 | Pembeli pilih produk | Buyer | Produk `approved` & `available`, `buyer != seller` | `available` | **Berjalan.** |
| 3 | Masuk ke keranjang | Buyer | Login, produk `available`, `quantity = 1` | Item masuk `cart_items` | **Berjalan**, tapi `CartRepository` crash jika produk di keranjang terhapus/ter-suspend. |
| 4 | Checkout | Buyer | Alamat, nama, telp, kurir, metode bayar | `cart_items` -> `orders` | **Berjalan** via `CheckoutPage` -> RPC `checkout_cart_or_items`. Ongkir masih di-hardcode `15000`/item di backend. |
| 5 | Validasi ketersediaan | System (RPC) | `moderation_status = 'approved'`, `status = 'available'`, `stock_quantity >= 1` | - | **Berjalan**, namun belum memvalidasi `profiles.account_status = 'active'` milik penjual. |
| 6 | Kunci stok sementara | System (RPC) | `ORDER BY id FOR UPDATE` pada `products` | `available` (`stock=1`) -> `sold` (`stock=0`), Order `pending_payment` | **Berjalan atomik.** Belum ada timer auto-release jika `payment_expires_at` lewat tanpa webhook. |
| 7 | Pembeli bayar | Buyer | Order `pending_payment`, `payment_url` dari `create-payment` | `payments.status = 'pending'` | **Terblokir di live:** `create-payment` belum ter-deploy & tidak cek expiry/reuse URL. |
| 8 | Verifikasi pembayaran | Backend (Webhook) | Signature Midtrans / token Xendit valid | `pending_payment` -> `paid` (`seller_wallets.pending_balance +`) | **Terblokir di live:** `payment-webhook` belum ter-deploy; Xendit non-PAID/EXPIRED keliru dipetakan jadi `'failed'`. |
| 9 | Penjual terima pesanan | Seller | Order berstatus `paid` | `paid` -> `processing` (`seller_process_order`) | **Opsional (Bisa dilewati):** Seller bisa langsung ke langkah 12 (`paid -> shipped`). |
| 10 | Penjual siapkan barang | Seller | Order `paid` / `processing` | `processing` | **Berjalan di UI** melalui `SellerShipmentPage`. |
| 11 | Unggah bukti pengemasan | Seller | 3 foto wajib (`pre_pack`, `packed`, `shipping_label`) ke bucket `evidence` | Data masuk `shipment_evidence` | **Berjalan**, namun jika RPC gagal setelah upload, 3 file menjadi orphan di Storage. |
| 12 | Penjual kirim barang | Seller | Bukti kemas + nomor resi + kurir | `paid`/`processing` -> `shipped` | **Berjalan**, tetapi `SellerShipmentPage` selalu hardcode default `_courier = 'JNE'` dan mengabaikan pilihan pembeli. |
| 13 | Nomor resi dicatat | Seller | `tracking_number` non-kosong | Tersimpan di `shipments` & `orders` | **Berjalan.** |
| 14 | Tracking diperbarui | System / Seller | Order `shipped` | Timeline dicatat di `order_timeline` | **Parsial:** Hanya timeline manual; belum ada integrasi API tracking kurir eksternal. |
| 15 | Kurir konfirmasi tiba | Admin / Kurir (atau Sistem) | Order `shipped` + bukti POD | `shipped` -> `delivered` (`inspection_deadline_at = now() + 2d`) | **Celah Keamanan (P0):** `mark_order_delivered` juga mengizinkan `seller_id` memanggilnya tanpa POD. |
| 16 | Pembeli terima barang | Buyer | Paket berstatus `delivered` | `delivered` | **Berjalan** via notifikasi / halaman detail pesanan. |
| 17 | Pembeli konfirmasi terima | Buyer | Order `delivered` | `delivered` -> `completed` | **Berjalan** via `buyer_confirm_delivery`. |
| 18 | Transaksi diselesaikan | System (RPC) | Konfirmasi buyer atau batas waktu inspeksi habis | `completed` | **Parsial:** Belum ada cron auto-complete setelah `inspection_deadline_at` lewat. |
| 19 | Pendapatan diproses | System (RPC) | Order `completed` atau dispute `resolved_release` | `pending_balance` -> `available_balance` (`wallet_transactions`) | **Celah (P1):** `buyer_confirm_delivery` silent-fail jika row `seller_wallets` belum ada; payout dapat diajukan via `request_seller_payout`. |

---

## 2. State Transition Diagrams (Aktual vs Usulan)

### 2.1 Lifecycle Pesanan (`orders.status`)
Saat ini terdapat status legacy (`pending_confirmation`, `confirmed`, `ready_for_pickup`, `rejected`) yang tercampur dengan C2C (`pending_payment`, `paid`, `processing`, `shipped`, `delivered`, `completed`, `cancelled`, `disputed`, `refunded`).

```mermaid
stateDiagram-v2
    [*] --> pending_payment : checkout_cart_or_items
    pending_payment --> paid : payment-webhook (PAID)
    pending_payment --> cancelled : webhook EXPIRED/FAILED atau Buyer Cancel / Auto-Expire
    paid --> processing : seller_process_order (WAJIB)
    paid --> cancelled : Seller Tolak / Auto-Cancel SLA Kirim (Refund)
    processing --> shipped : seller_submit_shipment
    shipped --> delivered : mark_order_delivered (Admin/Kurir/Buyer + POD)
    delivered --> completed : buyer_confirm_delivery / Auto-Complete 2x24h
    delivered --> disputed : buyer_open_dispute
    disputed --> completed : admin_resolve_dispute (resolved_release)
    disputed --> refunded : admin_resolve_dispute (resolved_refund + Restore Stock)
    completed --> [*]
    cancelled --> [*]
    refunded --> [*]
```

*Perbedaan utama usulan perbaikan vs aktual:*
1. Hapus bypass `paid -> shipped` (wajib lewat `processing` atau gabungkan status konfirmasi secara konsisten).
2. Cabut hak `seller` pada transisi `shipped -> delivered`.
3. Gunakan status `refunded` (bukan `cancelled`) saat `admin_resolve_dispute` memilih `resolved_refund`, dan kembalikan stok produk ke `available`.

### 2.2 Lifecycle Pembayaran (`payments.status`)
```mermaid
stateDiagram-v2
    [*] --> pending : checkout_cart_or_items
    pending --> paid : payment-webhook (PAID/SETTLED)
    pending --> expired : payment-webhook (EXPIRED) / Cron Expiry
    pending --> failed : payment-webhook (FAILED)
    paid --> refunded : admin_resolve_dispute (resolved_refund) / Auto-Cancel Paid Order
```

### 2.3 Lifecycle Pengiriman (`shipments.status`)
- **Aktual:** `preparing` dan `in_transit` didefinisikan di constraint tabel, namun tidak pernah dipakai (`seller_submit_shipment` langsung menulis `'shipped'`, `mark_order_delivered` menulis `'delivered'`).
- **Usulan:** Gunakan `preparing` saat `seller_process_order`, `shipped` saat `seller_submit_shipment`, `in_transit` saat update tracking kurir, dan `delivered` saat paket tiba.

### 2.4 Lifecycle Sengketa & Refund (`order_disputes.status`)
```mermaid
stateDiagram-v2
    [*] --> open : buyer_open_dispute (order -> disputed)
    open --> under_review : Admin mulai investigasi
    open --> resolved_refund : admin_resolve_dispute (Refund ke Buyer, Stok -> available)
    open --> resolved_release : admin_resolve_dispute (Dana ke Seller, Order -> completed)
    under_review --> resolved_refund
    under_review --> resolved_release
    under_review --> rejected : Sengketa ditolak -> Order completed
```

### 2.5 Lifecycle Payout (`payout_requests.status`)
```mermaid
stateDiagram-v2
    [*] --> pending : request_seller_payout (available_balance -)
    pending --> processing : admin_process_payout (processing)
    processing --> completed : admin_process_payout (completed + bukti transfer)
    pending --> rejected : admin_process_payout (rejected -> available_balance +)
    processing --> rejected : admin_process_payout (rejected -> available_balance +)
```
*Catatan perbaikan:* Blokir transisi `processing -> processing` di `admin_process_payout`, dan gunakan tipe transaksi ledger khusus (mis. `payout_reversal`) saat pengembalian saldo `rejected`.

---

## 3. Matriks Hak Akses per Role

| Tindakan | Buyer | Seller | Admin | System / Service Role |
| :--- | :---: | :---: | :---: | :---: |
| Checkout & Buat Pembayaran | Ya (`buyer_id = uid`) | Tidak (tidak boleh beli barang sendiri) | **Tidak** | - |
| Batalkan Order `pending_payment` | **Ya** (Perlu ditambahkan) | Tidak | Ya | Ya (Auto-Expire) |
| Verifikasi Pembayaran (Webhook) | Tidak | Tidak | Tidak | **Ya** (`service_role` only) |
| Proses Pesanan (`paid -> processing`) | Tidak | Ya (`seller_id = uid`) | Tidak | - |
| Upload Bukti & Resi (`shipped`) | Tidak | Ya (`seller_id = uid`) | Tidak | - |
| Tandai Tiba (`shipped -> delivered`) | Ya (dengan konfirmasi) | **Harus Diblokir** | Ya | Ya (Kurir / Cron) |
| Konfirmasi Terima (`completed`) | Ya (`buyer_id = uid`) | Tidak | Tidak | **Ya** (Auto-Complete 2d) |
| Ajukan Sengketa (`disputed`) | Ya (`buyer_id = uid`) | Tidak | Tidak | - |
| Resolusi Sengketa (Refund / Release) | Tidak | Tidak | **Ya** (`is_active_admin()`) | - |
| Ajukan Payout | Tidak | Ya (`seller_id = uid`) | Tidak | - |
| Proses Payout | Tidak | Tidak | **Ya** (`is_active_admin()`) | - |

---

## 4. Penanganan Kegagalan & Sengketa

1. **Idempotency Checkout & Webhook:**
   - `checkout_cart_or_items` menggunakan `p_idempotency_key` untuk mencegah duplikasi order jika user menekan tombol checkout dua kali atau jaringan putus saat menerima respons.
   - `process_payment_webhook` mengunci record `payments` dengan `FOR UPDATE` dan mengabaikan pemrosesan ulang jika status sudah `paid` / `refunded`.
2. **Kegagalan Upload Bukti (Orphan File):**
   - Upload ke Storage bucket `evidence` / `products` dilakukan sebelum RPC database. Jika RPC gagal, client harus melakukan `storage.remove(paths)` pada blok `catch` agar tidak menyisakan file yatim.
3. **Sengketa Aktif vs Payout:**
   - Selama order dalam status `disputed`, dana tetap berada di `pending_balance` dan belum masuk ke `available_balance`, sehingga seller **tidak dapat** mencairkan dana yang sedang disengketakan.
4. **Sengketa Selesai (Refund):**
   - `admin_resolve_dispute` wajib mengembalikan `products.status = 'available'` (hanya jika tidak ada order aktif lain pada produk tersebut) dan memisahkan status refund per-order apabila satu `checkout_group_id` terdiri atas beberapa seller.
