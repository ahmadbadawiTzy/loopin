# Loopin · Product Requirements Document

**Baseline AS-IS:** kode Flutter versi `1.0.1+2`, commit `e28b9a0`, dan migration hingga `20261207070000`. Metadata skema, bucket, dan publication diperiksa pada Supabase Loopin Dev tanggal 7 Desember 2026. Kriteria penerimaan di bawah dirumuskan dari UI dan kontrak backend yang tersedia.

## 1. Gambaran produk, masalah, dan visi

Loopin adalah marketplace C2C pakaian pre-loved. Pengguna dapat menemukan pakaian berdasarkan informasi produk, membeli atau menjual melalui transaksi langsung, serta mengikuti dana, pengiriman, dan penerimaan melalui catatan pesanan.

Pembeli membutuhkan cara untuk membandingkan barang dengan atribut yang konsisten dan mengetahui tindakan berikutnya setelah checkout. Penjual membutuhkan kanal untuk menampilkan barang, menerima pesanan, dan mencatat bukti pengiriman. Pengelola memerlukan antrean untuk moderasi, laporan, dan sengketa. Visi yang tercermin dalam implementasi adalah mendukung transaksi pakaian pre-loved yang dapat ditelusuri dari listing sampai penyelesaian pesanan. [Definisi produk dalam aplikasi](../lib/features/legal/presentation/legal_page.dart) · [BRD](BRD.md)

### Tujuan produk

- Membantu pembeli menemukan barang, menyimpan favorit, dan membeli barang yang tersedia.
- Memberi penjual cara mengelola listing, metode pembayaran, verifikasi, dan pengiriman.
- Menyediakan percakapan per produk, pemberitahuan, dan riwayat kejadian pesanan.
- Memberi Admin sarana moderasi dan penyelesaian sengketa dengan jejak tindakan.

### Pengguna dan akses

| Pengguna | Tanggung jawab dan akses |
| --- | --- |
| Pengunjung | Melihat katalog, detail produk publik, dan halaman legal. Login diperlukan untuk tindakan yang dilindungi. |
| Customer | Akun `role=user` sebagai pembeli. Menggunakan favorit, keranjang, checkout, pembayaran, chat, penerimaan, dan sengketa. |
| Seller | Akun `role=user` sebagai penjual. Mengelola listing miliknya, profil toko, metode pembayaran, dan transaksi ketika akun tersebut menjadi penjual. Pembuatan listing di UI meminta kontak WhatsApp. |
| Admin | Akun `role=admin` dan `account_status=active` untuk mengakses area administrasi. Memoderasi marketplace, memantau pesanan, dan menangani laporan serta sengketa. |

Customer dan Seller dapat menggunakan akun yang sama. Kepemilikan produk dan posisi `buyer_id` atau `seller_id` pada transaksi menentukan tindakan yang tersedia. [UserProfile](../lib/features/auth/models/user_profile.dart) · [Routing dan guard](../lib/core/router/app_router.dart) · [Validasi checkout dan transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql)

## 2. Fitur inti, kebutuhan fungsional, dan kriteria penerimaan

| ID | Kebutuhan fungsional AS-IS | Kriteria penerimaan yang dapat diperiksa |
| --- | --- | --- |
| FR-01 | Registrasi email, login email atau Google, logout, dan pemulihan kata sandi. | Kredensial valid atau token Google valid menghasilkan sesi. Registrasi tanpa sesi menampilkan arahan konfirmasi email. Akun suspended ditolak saat masuk. Event pemulihan yang cocok dengan UID sesi membuka formulir reset. [AuthRepository](../lib/features/auth/data/auth_repository.dart) · [LoginPage](../lib/features/auth/presentation/login_page.dart) |
| FR-02 | Katalog dan detail produk publik, beserta favorit bagi pengguna yang masuk. | Daftar umum menampilkan produk `available` dan `approved` yang dapat dibaca menurut RLS. Pencarian memfilter judul. Filter kategori, ukuran, kondisi, dan harga serta urutan harga atau terbaru mengubah hasil. Favorit tersimpan untuk akun terkait. [CatalogRepository](../lib/features/catalog/data/catalog_repository.dart) · [Wishlist](../lib/features/wishlist/wishlist_provider.dart) · [Kebijakan RLS marketplace](../supabase/migrations/20261207010000_c2c_marketplace_flow.sql) |
| FR-03 | Profil, foto avatar, kontak penjual, profil toko, dan penghapusan akun. | Profil dapat diperbarui. Penghapusan akun meminta sesi dan menjalankan Edge Function. Pesanan aktif menghalangi penghapusan. Percobaan penghapusan dicatat dan data pesanan yang dipertahankan dapat dianonimkan. [Profil](../lib/features/profile/presentation/profile_page.dart) · [delete-account](../supabase/functions/delete-account/index.ts) · [Migration penghapusan](../supabase/migrations/20261201020000_account_deletion_infrastructure.sql) |
| FR-04 | Pengelolaan produk, foto, dan visibilitas oleh pemilik. | Customer yang menjual melengkapi kontak WhatsApp dan mengisi listing dengan 1–5 foto. Produk baru tersimpan sebagai `available/pending`. Edit konten yang ditandai berubah mengembalikan moderasi ke `pending`. [Tambah produk](../lib/features/product/presentation/add_product_page.dart) · [ProductRepository](../lib/features/product/data/product_repository.dart) |
| FR-05 | Keranjang, beli langsung, dan checkout pilihan. | Dari detail atau keranjang, pembeli dapat checkout dengan nama penerima, telepon, dan alamat. SQL menolak pembelian barang sendiri atau barang yang tidak memenuhi syarat. Checkout berhasil menghasilkan grup dan referensi pembayaran, lalu membuka halaman pembayaran. [Keranjang](../lib/features/cart/presentation/cart_page.dart) · [CheckoutPage](../lib/features/order/presentation/checkout_page.dart) · [RPC checkout](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) |
| FR-06 | Penjual mengelola metode pembayaran. Pembeli memilih metode dan mengirim bukti setelah transfer. | UI menyediakan QRIS, transfer bank, e-wallet, dan metode lain. Metode yang dipilih disimpan sebagai snapshot pada order dan payment. Bukti valid memakai objek milik pembeli pada folder pesanan dan nominal sesuai tagihan. Status pesanan berubah ke `waiting_confirmation`. [SellerRepository](../lib/features/seller/data/seller_repository.dart) · [PaymentPage](../lib/features/order/presentation/payment_page.dart) · [RPC transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) |
| FR-07 | Verifikasi pembayaran oleh penjual terkait. | Penjual melihat bukti dan dapat menyetujui atau menolak dengan alasan. Persetujuan menghasilkan `processing`. Penolakan mengembalikan order ke `waiting_payment` dan menyimpan alasan. Kedua keputusan memperbarui timeline dan memberi tahu pembeli. [Antrean seller](../lib/features/seller/presentation/seller_payment_verifications_page.dart) · [RPC verifikasi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) |
| FR-08 | Pelacakan status, pembatalan sebelum pembayaran terverifikasi, pengiriman, penerimaan, dan sengketa. | Pembeli dapat membatalkan pada status menunggu bayar yang didukung. Penjual terkait dapat menyimpan resi dan tiga foto berbeda saat pesanan siap dikirim. Pembeli dapat mengonfirmasi penerimaan atau membuka sengketa pada status yang diizinkan. [Detail pesanan](../lib/features/order/presentation/order_detail_page.dart) · [Pengiriman](../lib/features/order/presentation/seller_shipment_page.dart) · [RPC transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) |
| FR-09 | Chat teks berbasis produk dan notifikasi in-app. | Ruang percakapan memakai kombinasi produk, pembeli, dan penjual. Pesan valid muncul lewat stream. Penerima dapat membaca notifikasi, menandai satu atau semua sebagai dibaca, dan membuka order atau chat terkait. [Chat dan notifikasi](../lib/features/chat/data/chat_repository.dart) · [Trigger pesan](../supabase/migrations/20261207010000_c2c_marketplace_flow.sql) · [Trigger pesanan](../supabase/migrations/20261207070000_realtime_notifications_and_chat.sql) |
| FR-10 | Laporan produk atau pengguna dan blokir penjual lokal. | Laporan dapat dikirim untuk target yang didukung. Pemblokiran menyembunyikan penjual dari tampilan yang menerapkannya dan dapat dibatalkan dari daftar penjual diblokir. Penyimpanan blokir dipisahkan per akun pada perangkat. [ReportRepository](../lib/features/report/data/report_repository.dart) · [BlockedUsersStore](../lib/features/report/data/blocked_users_store.dart) |
| FR-11 | Dashboard, moderasi, pengelolaan kategori, dan tindak lanjut laporan oleh Admin. | User biasa tidak dapat menjalankan RPC administrasi. Admin aktif dapat mengubah status listing atau user, mengelola kategori, dan memproses laporan. Perubahan yang berhasil tercatat di `admin_logs`. Kategori yang masih dipakai produk tidak dapat dihapus. [AdminRepository](../lib/features/admin/data/admin_repository.dart) · [RPC administrasi](../supabase/migrations/20261207040000_atomic_admin_actions.sql) |
| FR-12 | Pemeriksaan bukti sengketa, keputusan Admin, dan pencatatan refund manual. | Admin dapat menutup sengketa dengan keputusan pembatalan/refund atau penyelesaian. Untuk pembatalan yang sudah dibayar, status refund menjadi `pending`. UI detail pesanan memberi Seller terkait aksi pencatatan bukti. RPC juga menerima Admin aktif. [Moderasi sengketa](../lib/features/admin/presentation/admin_reports_page.dart) · [Detail pesanan](../lib/features/order/presentation/order_detail_page.dart) · [RPC sengketa dan refund](../supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql) |

## 3. Perjalanan pengguna dan navigasi

| Perjalanan | Jalur di aplikasi |
| --- | --- |
| Temukan dan beli | Beranda/Explore → detail `/product/:id` → Beli Langsung atau Keranjang `/cart` → `/checkout` → `/payment/:ref` → detail `/orders/:id`. |
| Jual dan penuhi pesanan | Profil atau aksi Jual → `/sell` → Produk Saya `/my-products`. Profil juga memberi akses ke pengaturan toko, metode bayar, verifikasi, dan Pesanan Masuk `/seller/orders`. Detail order yang siap dikirim membuka `/seller/orders/:id/ship`. |
| Komunikasi dan tindak lanjut | Detail produk → ruang `/chat/:id`; pengguna juga dapat masuk dari daftar `/chat`. `/notifications` membuka detail order atau percakapan berdasarkan tipe referensi. |
| Administrasi | Login Admin aktif → `/admin/dashboard` → produk, akun, kategori, pesanan, laporan, atau sengketa melalui AdminShell. Detail pesanan memakai rute bersama `/orders/:id`. |
| Pemulihan akun | `/forgot-password` → tautan email → callback Android → `/reset-password` jika event dan sesi pemulihan cocok. |

Splash menangani onboarding sesuai preferensi lokal. MainShell memiliki tab Beranda, Favorit, Pesanan, dan Profil. Router mendahulukan pemulihan sandi, meminta login pada rute terlindungi, dan mengarahkan Admin aktif dari rute marketplace yang dijaga ke dashboard. [Rute](../lib/core/router/route_names.dart) · [Router](../lib/core/router/app_router.dart) · [Splash](../lib/features/splash/presentation/splash_page.dart)

## 4. Aturan bisnis dan status transaksi

- **Ketersediaan.** Checkout membutuhkan akun pembeli aktif non-Admin, penjual aktif, produk yang disetujui, status `available`, stok mencukupi, dan ketiadaan transaksi aktif untuk produk. RPC mengunci baris, membuat satu order, satu order item berkuantitas 1, dan satu payment per produk unik. Produk ditandai `sold` dengan stok 0 ketika checkout berhasil.
- **Biaya dan tenggat.** Di RPC aktif, total tiap order adalah harga barang + Rp15.000 ongkir + Rp2.500 biaya layanan, dengan diskon 0. Tenggat pembayaran ditetapkan 24 jam sejak checkout baru. Kunci idempotensi yang sama untuk akun dan daftar barang yang sama mengembalikan grup sebelumnya, sedangkan daftar berbeda ditolak.
- **Metode bayar.** Checkout mengambil metode aktif pertama sesuai urutan jika tersedia. Metode yang dipilih di halaman pembayaran harus valid untuk penjual terkait. Pengajuan membutuhkan snapshot metode dan nominal persis sesuai total. Transfer dan refund fisik berlangsung di luar aplikasi.
- **Pengiriman.** Tindakan kirim mensyaratkan pesanan siap diproses dan penjual terkait. RPC memeriksa resi minimal lima karakter dan tiga objek berbeda di folder pesanan untuk foto sebelum dikemas, paket, dan label.
- **Sengketa.** Pembeli dapat mengajukan satu sengketa per order pada status dibayar yang diizinkan, dengan kategori dan deskripsi. Jika Admin membatalkan, barang yang belum dikirim kembali tersedia dan barang yang sudah dikirim disembunyikan. Refund manual yang diperlukan tetap tercatat sebagai menunggu sampai bukti dicatat.

| Peristiwa | Status order utama | Status payment / proof |
| --- | --- | --- |
| Checkout baru | `waiting_payment` | `pending` / belum ada |
| Pembeli mengajukan bukti | `waiting_confirmation` | `proof_submitted` / `submitted` |
| Seller menyetujui | `processing` | `verified` / `verified` |
| Seller menolak | `waiting_payment` | `rejected` / `rejected` |
| Buyer membatalkan saat menunggu bayar | `cancelled` | `failed` / riwayat bukti dipertahankan jika ada |
| Seller mengirim barang | `shipped` | Status pembayaran tetap |
| Buyer menerima barang | `completed` | Status pembayaran tetap |
| Buyer membuka sengketa | `disputed` | Status pembayaran tetap |
| Admin memutuskan sengketa | `cancelled` atau `completed` | Tracking refund terpisah di sengketa bila diperlukan |

UI dan beberapa RPC juga menerima status kompatibilitas dari data lama. Tabel merangkum jalur transaksi manual saat ini. [Model Order](../lib/features/order/models/order.dart) · [RPC transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) · [Resolusi sengketa](../supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql)

## 5. Kebutuhan nonfungsional dan batas sistem

| Aspek | Implementasi yang dapat ditelusuri |
| --- | --- |
| Otorisasi | Supabase Auth menyediakan sesi. GoRouter menjaga rute, sementara RLS dan pemeriksaan aktor di RPC membatasi akses data dan perubahan. Admin aktif divalidasi di server. [Guard Flutter](../lib/core/router/app_router.dart) · [Kebijakan profil dan Storage](../supabase/migrations/20261201010000_harden_rls_and_storage.sql) · [Penyelarasan akses hosted](../supabase/migrations/20261207050000_hosted_policy_alignment.sql) |
| Foto dan kerahasiaan | Loopin Dev memiliki bucket publik `products` dan `avatars`, serta bucket privat `evidence`, `payment-proofs`, dan `seller-qris`. Kelimanya membatasi 5 MiB dan mendukung JPEG, PNG, WebP. Repository menggunakan URL publik atau signed URL sesuai bucket dan data. [Konstanta](../lib/core/constants/app_constants.dart) · [ProductRepository](../lib/features/product/data/product_repository.dart) · [OrderRepository](../lib/features/order/data/order_repository.dart) |
| Konsistensi | Checkout, verifikasi, pengiriman, dan tindakan Admin tertentu memusatkan perubahan data di RPC. Pengunggahan gambar dan penulisan data bisnis dilakukan dalam permintaan terpisah, sehingga kegagalan parsial tetap mungkin. [RPC transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) · [RPC administrasi](../supabase/migrations/20261207040000_atomic_admin_actions.sql) |
| Respons antarmuka | Query katalog memakai pagination, gambar produk diolah sebelum upload, dan stream chat/notifikasi memberi pembaruan data. Repository notifikasi menampilkan maksimal 50 entri terbaru. [Katalog](../lib/features/catalog/data/catalog_repository.dart) · [Foto produk](../lib/features/product/data/product_repository.dart) · [Chat dan notifikasi](../lib/features/chat/data/chat_repository.dart) |
| Auditabilitas | `order_timeline` menyimpan kejadian pesanan. `admin_logs` menyimpan aksi pengelolaan tertentu. Bukti pembayaran, pengiriman, sengketa, dan refund disimpan menurut alurnya. [RPC transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) · [RPC administrasi](../supabase/migrations/20261207040000_atomic_admin_actions.sql) |
| Platform dan integrasi | Diagram deployment menyorot Android dengan `id.loopin.app`, callback Auth, dan Supabase terkelola. Alur jaringan bergantung pada koneksi perangkat. Preferensi onboarding, riwayat dilihat, dan blokir penjual memakai penyimpanan lokal. [Manifest Android](../android/app/src/main/AndroidManifest.xml) · [VisitHistory](../lib/core/config/visit_history.dart) · [BlockedUsersStore](../lib/features/report/data/blocked_users_store.dart) |

### Ruang lingkup dan keterbatasan

- Ruang lingkup mencakup marketplace, transaksi manual per pesanan, komunikasi dalam aplikasi, dan administrasi. Payment gateway, escrow, wallet/payout aktif, dan push notification tidak ditemukan pada alur Flutter saat ini. Tabel wallet dan payout historis tetap ada pada Supabase Dev.
- Ongkir menggunakan nilai tetap dari RPC. Kurir dan resi dicatat melalui aplikasi. Integrasi tarif dinamis, tracking ekspedisi otomatis, dan pengembalian dana otomatis tidak ditemukan pada jalur tersebut.
- SQL menyediakan fungsi kedaluwarsa pembayaran dan penyelesaian otomatis. Repo tidak mendefinisikan scheduler yang memanggil kedua fungsi dan metadata Dev tidak memiliki `cron.job`. Pengajuan bukti tetap diperiksa terhadap tenggat pada RPC, sementara transisi otomatis bergantung pada eksekusi fungsi.
- Daftar dan detail pesanan Flutter memakai `FutureProvider`. Tabel `orders` ada pada publication Realtime, sementara stream pembaruan in-app yang digambarkan digunakan untuk chat dan notifikasi.
- Audit ini memverifikasi kontrak kode dan metadata Supabase Dev. Konfigurasi atau perilaku yang khusus lingkungan produksi, SLA, dan target kinerja kuantitatif belum terverifikasi.

[Ruang lingkup legal](../lib/features/legal/presentation/legal_page.dart) · [Fungsi transaksi](../supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql) · [Provider pesanan](../lib/features/order/providers/order_provider.dart) · [UML dan ERD](UML/README.md)
