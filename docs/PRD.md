# PRD — Loopin (Marketplace Pakaian Preloved)

| Item | Nilai |
|---|---|
| Versi | 0.2 (Revisi Arsitektur Backend: Migrasi ke Firebase Spark Plan) |
| Tanggal | 2026-10-29 |
| Dokumen pendamping | [`AI.md`](./AI.md) — aturan engineering, security, dan workflow untuk AI coding agent |
| Status implementasi | **Arsitektur backend dimigrasikan ke Firebase Spark Plan (Free). Kerangka Flutter masih berupa scaffold awal; fitur MVP Flutter belum diimplementasikan.** |

## 0. Cara Membaca Dokumen

- **PRD.md** menjelaskan *apa* yang dibuat dan *mengapa*. **AI.md** menjelaskan *bagaimana* agent mengerjakannya dengan aman. Jika keduanya tampak bertentangan, ikuti urutan prioritas di `AI.md` bagian A dan laporkan konflik tersebut.
- Pembeda jenis informasi:
  - **Fakta** — hasil pemeriksaan langsung (lihat 0.1).
  - **DD-xx** — Keputusan Desain yang diambil dokumen ini agar agent tidak menebak. Dapat diubah oleh pemilik project sebelum implementasi dimulai.
  - **AS-xx** — Asumsi yang belum diverifikasi.
  - **OQ-xx** — Open Question yang perlu dijawab pemilik project.
  - Daftar lengkap ada di bagian L.
- Target numerik (waktu, ukuran, persentase) adalah **sasaran yang harus diverifikasi**, bukan hasil pengujian.
- Prioritas memakai MoSCoW: **Must**, **Should**, **Could**, **Won't** (untuk MVP).

### 0.1 Kondisi Project Sekarang (Fakta)

Pemeriksaan langsung pada 2026-10-29 di direktori project Loopin:

| Pemeriksaan | Hasil |
|---|---|
| Source Flutter | Kerangka Flutter berupa project scaffold dasar (`lib/main.dart` demo counter, satu test di `test/widget_test.dart`). Fitur marketplace, autentikasi, dan area admin belum diimplementasikan dalam kode. |
| Platform | android/, ios/, web/, windows/ tersedia dari scaffold; target rilis produk adalah **Android saja**. applicationId sementara `com.example.loopin` (wajib diganti sebelum rilis produksi). |
| Dependency / SDK | `pubspec.yaml` berisi konfigurasi standar Flutter (`cupertino_icons`, `flutter_lints`). SDK environment Dart `^3.13.4`, Flutter stabil. Dependensi Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`) akan ditambahkan pada Fase 0. |
| Backend & Database | **Target arsitektur aktif: Firebase Spark Plan (Gratis).** Layanan backend utama mencakup Firebase Authentication, Cloud Firestore, Firebase Cloud Storage, dan Firebase Security Rules. Cloud Functions **tidak digunakan** karena memerlukan Blaze Plan berbayar. |
| Riwayat Migrasi | Catatan arsitektur sebelumnya (Supabase PostgreSQL / RLS / RPC / Storage) pada laporan terdahulu (`PHASE_0_REPORT.md`, `PHASE_1_REPORT.md`, `DATABASE_SETUP.md`) dicatat semata-mata sebagai konteks riwayat migrasi teknis dan **tidak lagi berlaku** sebagai target arsitektur aktif. Seluruh skema relasional, SQL migration, dan pgTAP test suite digantikan oleh Cloud Firestore NoSQL, Firebase Security Rules, dan Firebase Local Emulator Suite. |
| Config & Credentials | Pengaturan client menggunakan `google-services.json` (Android) dan `firebase_options.dart`. Secret server atau private service account key **dilarang keras** dibundel ke dalam aplikasi client. |
| Wireframe | `docs/wireframe/Wireframe LOOPIN.html`: bundle 16 layar sebagai acuan visual/alur dasar. Detail pemetaan layar lama ke MVP ada di `docs/WIREFRAME_MAPPING.md`. |

**Kesimpulan:** Seluruh panduan arsitektur dan spesifikasi teknis dalam dokumen ini telah beralih sepenuhnya ke **Firebase Spark Plan**. AI coding agent wajib mematuhi batasan paket gratis (free-tier-first) dan tidak mengasumsikan keberadaan server kustom, Cloud Functions, atau fitur berbayar lainnya.

---

## A. Product Overview

### A.1 Nama dan Deskripsi
**Loopin** adalah aplikasi Android marketplace pakaian preloved. Pengguna dapat menjual pakaian bekas layak pakai dan menemukan pakaian dari pengguna lain. Transaksi (negosiasi, pembayaran, pengiriman) dilakukan langsung antara pembeli dan penjual melalui **WhatsApp**. Loopin berfungsi sebagai platform penemuan produk dan penghubung, bukan pemroses transaksi.

### A.2 Latar Belakang (hipotesis yang perlu divalidasi — AS-05)
Pakaian layak pakai sering menumpuk di lemari karena tidak cocok ukuran atau sudah tidak digunakan. Menjualnya lewat grup chat atau media sosial umum cenderung tidak terstruktur: sulit dicari berdasarkan ukuran, kategori, atau harga, informasi kondisi tidak seragam, dan tidak ada moderasi.

### A.3 Problem Statement
Penjual pakaian preloved individu dan pembeli yang mencari pakaian bekas berkualitas belum memiliki tempat khusus yang terstruktur (kategori, filter, informasi kondisi baku) dengan moderasi dasar, namun tetap sederhana karena transaksi berlangsung lewat WhatsApp.

### A.4 Tujuan Produk
1. Penjual dapat mengunggah produk lengkap dengan foto, ukuran, harga, dan kondisi dalam beberapa langkah mudah.
2. Pembeli dapat menemukan produk melalui pencarian dan filter, lalu menghubungi penjual lewat WhatsApp dengan satu ketukan.
3. Admin dapat memoderasi produk, pengguna, kategori, dan laporan langsung dari aplikasi yang sama.
4. Aplikasi aman secara desain (*secure by design*) melalui **Firebase Security Rules** di Cloud Firestore dan Cloud Storage, serta siap dipublikasikan ke Google Play Store.
5. Biaya infrastruktur awal Rp 0 dengan memanfaatkan kuota **Firebase Spark Plan** secara optimal dan hemat resource.

### A.5 Target Pengguna
- **Penjual individu** — menjual pakaian pribadi yang sudah tidak terpakai.
- **Pembeli hemat** — mencari pakaian bekas layak pakai dengan harga lebih terjangkau.
- **Admin / pemilik platform** — memoderasi konten, kategori, laporan, dan status akun pengguna.

### A.6 Value Proposition
- Katalog khusus pakaian preloved dengan kategori, ukuran, harga, dan kondisi yang terstandar.
- Tanpa checkout atau akun pembayaran rumit: cukup hubungi penjual via WhatsApp.
- Moderasi produk dan fitur pelaporan untuk menekan peredaran barang bermasalah atau penipuan.
- Ringan, cepat, dan bekerja secara efisien dengan pemanfaatan cache lokal Cloud Firestore.

### A.7 Batasan MVP
- Platform: **Android saja**. Satu aplikasi Flutter untuk role `user` dan `admin` (area admin berada di dalam aplikasi, bukan website atau dashboard terpisah).
- Tanpa payment gateway, checkout, keranjang belanja, order management, atau chat internal. Loopin **tidak** menjamin pembayaran maupun penyelesaian transaksi.
- Autentikasi: **Email dan password saja** (DD-13). Tanpa login sosial (Google/Apple) atau OTP SMS pada MVP.
- Backend: **Firebase Spark Plan (Free Tier)**. Menggunakan Firebase Authentication, Cloud Firestore, Firebase Cloud Storage, dan Firebase Security Rules. Tanpa Cloud Functions.
- Bahasa antarmuka: Indonesia. Mata uang: Rupiah (IDR).
- Daftar lengkap fitur di luar cakupan MVP ada di bagian K.

---

## B. User Roles dan Permissions

Satu aplikasi Flutter, satu halaman login. Setelah login, role diverifikasi dari dokumen Firestore pengguna (`/profiles/{uid}.role`) dan pengguna diarahkan ke area yang sesuai. Satu akun `user` dapat bertindak sebagai pembeli sekaligus penjual.

### B.1 Matriks Hak Akses

| Kemampuan | Guest | User | Admin |
|---|:--:|:--:|:--:|
| Melihat beranda, katalog, detail produk (hanya produk publik yang disetujui) | ✔ | ✔ | ✔ |
| Pencarian, filter, pengurutan katalog | ✔ | ✔ | ✔ |
| Melihat tombol dan mengakses nomor WhatsApp penjual | ✖ | ✔ | ✖ |
| Registrasi, login, reset password | ✔ | — | — |
| Kelola profil sendiri (nama, kota, nomor WA) | ✖ | ✔ | ✔ (profil sendiri) |
| Menambah produk baru | ✖ | ✔ | ✖ |
| Edit, hapus, ubah status ketersediaan produk **milik sendiri** | ✖ | ✔ | ✖ |
| Melihat produk milik sendiri di "Produk Saya" (semua status moderasi) | ✖ | ✔ | — |
| Melaporkan produk atau pengguna lain | ✖ | ✔ | ✖ |
| Melihat seluruh produk (semua status moderasi & ketersediaan) | ✖ | ✖ | ✔ |
| Moderasi produk (approve, reject, suspend, restore, delete) | ✖ | ✖ | ✔ |
| Melihat daftar pengguna | ✖ | ✖ | ✔ |
| Suspend / reaktivasi akun pengguna | ✖ | ✖ | ✔ (bukan diri sendiri, bukan sesama admin) |
| CRUD kategori produk | ✖ | ✖ (hanya baca kategori aktif) | ✔ |
| Melihat antrean laporan dan menindaklanjutinya | ✖ | ✖ (hanya melihat laporan miliknya) | ✔ |
| Dashboard statistik ringkas | ✖ | ✖ | ✔ |
| Melihat audit log aktivitas admin | ✖ | ✖ | ✔ (Could) |

### B.2 Tindakan yang Dilarang

**Guest:**
- Mengakses nomor WhatsApp penjual (nomor dilindungi dalam koleksi terpisah yang memerlukan autentikasi).
- Menulis, mengubah, atau menghapus data apa pun di Firestore dan Storage.
- Mengakses area admin atau rute terproteksi.

**User:**
- Mengubah `role`, `account_status`, atau field moderasi miliknya sendiri maupun milik orang lain.
- Mengubah, menimpa, atau menghapus produk, gambar, atau profil milik orang lain.
- Mengakses data atau fungsi moderasi admin, membaca laporan milik orang lain, atau membaca audit log (`admin_logs`).
- Mengelola kategori atau memanipulasi status akun pengguna lain.

**Admin:**
- Membuat akun admin baru atau mempromosikan user menjadi admin dari dalam aplikasi (admin ditetapkan di luar aplikasi oleh pemilik project melalui Firebase Console atau script Admin SDK — DD-08).
- Men-suspend dirinya sendiri atau sesama admin; mengubah role pengguna lain menjadi admin dari dalam aplikasi.
- Menyunting konten fisik produk milik user (hanya melakukan moderasi status, bukan mengubah judul, harga, atau foto).
- Mengubah atau menghapus baris audit log (`admin_logs` bersifat *append-only*).
- Membuat listing produk marketplace atau membuat laporan (akun admin didedikasikan khusus untuk operasional moderasi — DD-09).

---

## C. Functional Requirements

Semua requirement berstatus **belum diimplementasikan** pada kode Flutter. Aktor "Sistem" berarti perilaku otomatis aplikasi client yang divalidasi oleh Firebase SDK dan Firebase Security Rules.

### C.1 Autentikasi dan Profil

#### FR-AUTH-001 — Registrasi akun
- **Aktor:** Guest · **Prioritas:** Must
- **Deskripsi:** Guest mendaftar menggunakan email, password, dan nama lengkap. Nomor WhatsApp tidak diwajibkan saat registrasi, tetapi wajib diisi sebelum mengunggah produk pertama kali (FR-PRODUCT-002).
- **Acceptance criteria:**
  - Validasi sisi client: format email valid, password minimal 8 karakter, nama lengkap 2–60 karakter; pesan error berbahasa Indonesia.
  - Registrasi memanggil Firebase Authentication `createUserWithEmailAndPassword`.
  - Setelah akun Auth terbuat, aplikasi menulis dokumen awal ke Firestore pada path `/profiles/{uid}` dengan field `role: 'user'`, `account_status: 'active'`, `email: user.email`, `full_name: nama`, dan `created_at: request.time`.
  - Firebase Security Rules memvalidasi pembuatan dokumen: `request.resource.data.role == 'user'` dan `request.resource.data.account_status == 'active'`. Percobaan memanipulasi payload dengan menyisipkan `role: 'admin'` wajib ditolak oleh Security Rules (diuji pada test suite).
  - Jika email verification diaktifkan (AS-06), sistem mengirimkan email verifikasi dan membatasi akses hingga email diverifikasi.
  - Tombol submit dinonaktifkan (*disabled*) selama proses registrasi berlangsung untuk mencegah submit ganda.
  - Pesan error autentikasi bersifat aman dan ramah pengguna tanpa membocorkan rincian internal.

#### FR-AUTH-002 — Login
- **Aktor:** Guest · **Prioritas:** Must
- **Deskripsi:** Login dengan email dan password pada satu pintu/halaman login yang sama untuk `user` dan `admin`.
- **Acceptance criteria:**
  - Kredensial valid membuat sesi Firebase Auth dan memuat dokumen profil `/profiles/{uid}` untuk menentukan pengalihan berdasarkan role (FR-AUTH-005).
  - Kredensial salah menampilkan pesan kesalahan generik ("Email atau kata sandi salah").
  - Akun dengan `account_status == 'suspended'` ditolak masuk: sesi Firebase Auth segera di-sign out dan pengguna melihat dialog/pesan pemberitahuan pemblokiran akun.
  - Sesi login bertahan (*persisted*) secara otomatis oleh Firebase Auth SDK saat aplikasi ditutup dan dibuka kembali.
  - Kegagalan koneksi jaringan menampilkan pesan error yang aman dengan opsi coba lagi (*retry*).

#### FR-AUTH-003 — Logout
- **Aktor:** User, Admin · **Prioritas:** Must
- **Acceptance criteria:**
  - Menekan tombol keluar memunculkan dialog konfirmasi.
  - Konfirmasi positif memicu `FirebaseAuth.instance.signOut()`, membersihkan cache state memori lokal (Riverpod provider di-invalidate).
  - Pengguna dialihkan ke halaman login/guest; tombol *Back* pada Android tidak dapat mengembalikan tampilan ke halaman terproteksi.

#### FR-AUTH-004 — Reset password
- **Aktor:** Guest · **Prioritas:** Must
- **Deskripsi:** Pengguna meminta tautan reset password ke email terdaftar melalui Firebase Auth `sendPasswordResetEmail`.
- **Acceptance criteria:**
  - Pesan konfirmasi pengiriman email reset selalu sama terlepas dari apakah email terdaftar atau tidak (mencegah *user enumeration attack*).
  - Tautan reset password memfasilitasi penggantian kata sandi melalui alur web aman bawaan Firebase Auth atau deep link aplikasi.
  - Batasan laju pengiriman (*rate limit*) Firebase Auth ditangani dengan pesan ramah jika pengguna meminta reset terlalu sering.

#### FR-AUTH-005 — Pengalihan berdasarkan role dan penjaga sesi
- **Aktor:** Sistem · **Prioritas:** Must
- **Acceptance criteria:**
  - Saat startup atau perubahan auth state, aplikasi memuat dokumen `/profiles/{uid}`:
    - Jika `role == 'admin'` dan `account_status == 'active'` → navigasi ke Dashboard Admin.
    - Jika `role == 'user'` dan `account_status == 'active'` → navigasi ke Beranda User.
    - Jika `account_status == 'suspended'` → paksa sign-out + tampilkan alasan pemblokiran.
    - Jika tidak ada sesi aktif → navigasi ke area Guest / Beranda publik.
  - Router guard (GoRouter redirect) hanya berfungsi untuk kenyamanan UX. Seluruh keamanan data di backend ditegakkan secara mutlak oleh **Firebase Security Rules** (setiap query/tulis admin dari akun non-admin ditolak dengan *permission-denied*).
  - Status role diambil langsung dari dokumen Firestore `/profiles/{uid}`, bukan dari local storage atau metadata client yang dapat dimanipulasi.

#### FR-AUTH-006 — Penghapusan akun
- **Aktor:** User · **Prioritas:** Should (menjadi **Must sebelum rilis Play Store** sesuai kebijakan Google Play)
- **Acceptance criteria:**
  - Pengguna dapat meminta penghapusan akun dari halaman Profil dengan konfirmasi eksplisit dan autentikasi ulang (*reauthentication* bila diperlukan oleh Firebase Auth).
  - Data pribadi pada `/profiles/{uid}`, `/seller_contacts/{uid}`, produk milik pengguna di `/products`, dan file gambar di Firebase Storage dihapus.
  - Karena Firebase Spark Plan tidak mendukung Cloud Functions background triggers, pembersihan data dilakukan oleh aplikasi client menggunakan operasi *batch/transaction* terstruktur sebelum menghapus akun Auth via `currentUser.delete()`.
  - Jika penghapusan cascade client mengalami kendala, mekanisme skrip administratif lokal menggunakan Firebase Admin SDK disiapkan untuk pembersihan sisa data.
  - Akun admin tidak dapat dihapus melalui fitur ini.

#### FR-PROFILE-001 — Profil pengguna
- **Aktor:** User, Admin (profil sendiri) · **Prioritas:** Must
- **Deskripsi:** Melihat informasi akun dan memperbarui nama lengkap, nomor WhatsApp, serta kota penjual. Email ditampilkan sebagai informasi *read-only*.
- **Acceptance criteria:**
  - Nomor WhatsApp divalidasi dan dinormalisasi ke format internasional (digit saja, diawali `62` untuk Indonesia, panjang 9–15 digit sesuai standar E.164).
  - Nomor WhatsApp disimpan pada koleksi terlindungi `/seller_contacts/{uid}` untuk melindungi privasi kontak dari scraping (hanya terbaca oleh user login aktif).
  - Pembaruan dokumen `/profiles/{uid}` dibatasi oleh Security Rules: pengguna hanya dapat memperbarui `full_name`, `city`, dan `updated_at`. Percobaan mengubah field `role` atau `account_status` ditolak oleh Security Rules.
  - Perubahan tersimpan secara realtime/offline di Firestore dan segera terlihat pada UI; pesan error ditampilkan jika transaksi gagal.

#### FR-PROFILE-002 — Kota penjual (opsional)
- **Aktor:** User · **Prioritas:** Could
- **Acceptance criteria:** Field teks opsional maksimal 60 karakter; jika diisi, kota penjual ditampilkan pada kartu atau halaman detail produk untuk memberi konteks transaksi COD/pengiriman lokal via WhatsApp.

#### FR-LEGAL-001 — Kebijakan Privasi dan Syarat Penggunaan
- **Aktor:** Guest, User · **Prioritas:** Must (syarat wajib Google Play)
- **Acceptance criteria:** Halaman dan tautan Kebijakan Privasi serta Syarat Penggunaan dapat diakses dari halaman registrasi dan profil. Teks memuat penegasan bahwa Loopin hanya bertindak sebagai media penemuan barang, dan seluruh transaksi, kesepakatan harga, pembayaran, serta pengiriman merupakan tanggung jawab pribadi masing-masing pihak melalui WhatsApp.

---

### C.2 Beranda, Katalog, dan Pencarian

#### FR-HOME-001 — Beranda
- **Aktor:** Guest, User · **Prioritas:** Must
- **Acceptance criteria:**
  - Menampilkan search bar, daftar chip kategori aktif, dan daftar produk publik terbaru.
  - Mendukung *pull-to-refresh* dan *infinite scroll pagination*.
  - Menyediakan *skeleton loading*, *error state* dengan tombol coba lagi, dan *empty state* yang informatif.

#### FR-CATALOG-001 — Katalog produk
- **Aktor:** Guest, User · **Prioritas:** Must
- **Deskripsi:** Daftar produk publik dengan foto utama, judul, harga, ukuran, dan badge kondisi pakaian.
- **Acceptance criteria:**
  - Hanya menampilkan produk yang memenuhi syarat publik: `status == 'available'` dan `moderation_status == 'approved'`.
  - Query Firestore: `.where('status', '==', 'available').where('moderation_status', '==', 'approved').orderBy('created_at', 'desc').limit(20)`.
  - Pagination 20 item per halaman menggunakan cursor `startAfterDocument` untuk menghemat kuota pembacaan Firestore (Spark Plan: 50.000 reads/hari).
  - Produk yang berstatus `pending`, `rejected`, `suspended`, atau `sold`/`hidden` tidak akan pernah dikembalikan oleh query katalog publik dan ditolak oleh Security Rules jika diakses langsung oleh guest/user lain.

#### FR-CATALOG-002 — Pencarian produk
- **Aktor:** Guest, User · **Prioritas:** Must
- **Deskripsi:** Pencarian kata kunci pada judul produk secara efisien di Cloud Firestore tanpa memerlukan layanan pihak ketiga berbayar (Algolia/Typesense) agar tetap memenuhi ketentuan Spark Plan.
- **Acceptance criteria:**
  - Produk menyimpan array kata kunci huruf kecil (`search_keywords`) yang digenerate otomatis saat pembuatan/pengeditan produk dari token kata pada judul (misalnya: `["kemeja", "flanel", "uniqlo", "merah", "pria"]`).
  - Pencarian memanfaatkan filter `.where('search_keywords', 'array-contains', keyword.toLowerCase())` atau pencarian awalan string (*prefix query* `title >= query` dan `title <= query + '\uf8ff'`).
  - Input pencarian menggunakan *debounce* (target ±400 ms) minimal 2 karakter untuk mencegah pembacaan data Firestore berlebih saat pengguna sedang mengetik.
  - Hasil kosong menampilkan *empty state* dengan saran kata kunci lain.

#### FR-CATALOG-003 — Filter kategori, ukuran, dan harga
- **Aktor:** Guest, User · **Prioritas:** Must
- **Acceptance criteria:**
  - Pengguna dapat memfilter berdasarkan kategori (`category_id`), satu atau beberapa ukuran (`size`), dan rentang harga (`price >= minPrice` dan `price <= maxPrice`).
  - Kombinasi filter dan pengurutan didukung oleh indeks komposit Cloud Firestore yang didefinisikan secara resmi di `firestore.indexes.json`.
  - Validasi sisi client: nilai harga minimum tidak boleh melebihi harga maksimum; nilai angka non-negatif.
  - Filter aktif ditampilkan dalam bentuk chip dan dapat dihapus satu per satu atau di-reset sekaligus.

#### FR-CATALOG-004 — Pengurutan
- **Aktor:** Guest, User · **Prioritas:** Should
- **Acceptance criteria:** Pilihan pengurutan: Terbaru (`created_at desc`), Harga Terendah (`price asc`), dan Harga Tertinggi (`price desc`). Pengurutan konsisten dengan pagination cursor Firestore tanpa terjadi duplikasi item antar halaman.

---

### C.3 Produk

#### FR-PRODUCT-001 — Detail produk
- **Aktor:** Guest, User · **Prioritas:** Must
- **Acceptance criteria:**
  - Menampilkan galeri foto produk (carousel/swipe), judul produk, harga dalam format Rupiah terstandar (contoh: "Rp 150.000"), nama kategori, ukuran, kondisi, catatan minus/kondisi, deskripsi lengkap, tanggal tayang, nama penjual, dan kota penjual.
  - Foto produk dibaca langsung dari field array `images` pada dokumen produk (berisi `storage_path` dan `download_url`) untuk meminimalkan operasi pembacaan Firestore.
  - Produk non-publik (belum disetujui, ditolak, atau disembunyikan) yang dibuka melalui tautan/ID langsung akan menampilkan "Produk tidak tersedia", kecuali dibuka oleh pemilik produk itu sendiri atau admin.
  - Pemilik produk melihat badge status ketersediaan dan badge status moderasi pada produk miliknya.
  - Terdapat disclaimer transaksi mandiri bahwa seluruh proses jual-beli terjadi di luar Loopin melalui WhatsApp.

#### FR-PRODUCT-002 — Tambah produk
- **Aktor:** User · **Prioritas:** Must
- **Deskripsi:** Formulir mengunggah produk preloved dengan 1–5 lembar foto.
- **Acceptance criteria:**
  - Validasi field input: judul 3–80 karakter; deskripsi 10–1000 karakter; harga bilangan bulat 1.000–100.000.000 Rupiah; kategori aktif; ukuran dari opsi baku; kondisi dari opsi baku; catatan minus opsional ≤ 300 karakter.
  - Pengguna wajib memiliki nomor WhatsApp pada profil sebelum dapat menambah produk. Jika belum, diarahkan untuk melengkapi profil terlebih dahulu.
  - Alur proses:
    1. Buat ID unik produk di client (`doc(collection(db, 'products')).id`).
    2. Kompresi foto di perangkat (target file ≤ 2 MB, sisi terpanjang ≤ 1600 px).
    3. Unggah 1–5 file foto ke Firebase Storage pada path `product_images/{seller_id}/{product_id}/{image_id}.{ext}`.
    4. Simpan dokumen produk ke Firestore dengan `seller_id: user.uid`, `status: 'available'`, `moderation_status: 'pending'`, array `images`, array `search_keywords`, dan server timestamp.
  - Security Rules memastikan: `request.resource.data.moderation_status == 'pending'` dan `request.resource.data.seller_id == request.auth.uid`. Upaya menetapkan status `approved` secara mandiri wajib ditolak oleh Security Rules.
  - Pengguna berstatus `suspended` ditolak oleh Security Rules saat mencoba mengunggah foto atau menyimpan produk.
  - Notifikasi sukses ditampilkan bahwa produk berhasil diunggah dan sedang menunggu peninjauan admin.

#### FR-PRODUCT-003 — Edit produk milik sendiri
- **Aktor:** User · **Prioritas:** Must
- **Acceptance criteria:**
  - Hanya pemilik produk (`seller_id == request.auth.uid`) yang diizinkan mengedit dokumen. Percobaan mengedit produk milik pengguna lain ditolak keras oleh Security Rules.
  - Setiap perubahan pada konten produk (judul, deskripsi, harga, kategori, ukuran, kondisi, atau pergantian foto) **wajib mengembalikan `moderation_status` menjadi `'pending'`** (DD-03). Security Rules menegakkan aturan bahwa update field konten hanya diizinkan jika `request.resource.data.moderation_status == 'pending'`.
  - Pemilik produk tidak dapat mengubah field `moderation_status` menjadi status selain `pending`, dan tidak dapat mengubah field `moderated_by` atau `moderated_at`.
  - Pengguna diberi dialog peringatan sebelum menyimpan perubahan bahwa produk akan ditinjau ulang oleh admin dan sementara waktu tidak tampil di katalog publik.

#### FR-PRODUCT-004 — Hapus produk milik sendiri
- **Aktor:** User · **Prioritas:** Must
- **Acceptance criteria:**
  - Konfirmasi dialog sebelum penghapusan permanen.
  - Menghapus dokumen produk dari Firestore dan menghapus seluruh file foto terkait di Firebase Storage.
  - Percobaan menghapus produk milik pengguna lain ditolak oleh Firestore dan Storage Security Rules.
  - Produk segera terhapus dari daftar "Produk Saya" dan katalog.

#### FR-PRODUCT-005 — Informasi kondisi pakaian
- **Aktor:** User (mengisi), Guest/User (melihat) · **Prioritas:** Must
- **Acceptance criteria:** Kondisi wajib dipilih dari 3 opsi baku: `like_new` ("Seperti baru"), `good` ("Baik"), atau `fair` ("Layak pakai, ada tanda pemakaian"). Catatan kondisi (minus cacat/noda) opsional hingga 300 karakter. Badge kondisi ditampilkan pada kartu katalog dan detail produk.

#### FR-PRODUCT-006 — Status ketersediaan
- **Aktor:** User · **Prioritas:** Must (available/sold), Should (hidden)
- **Deskripsi:** Penjual dapat mengubah status ketersediaan barang menjadi `available` (tersedia), `sold` (terjual), atau `hidden` (disembunyikan sementara). Status ini **terpisah** dari status moderasi admin (DD-02).
- **Acceptance criteria:**
  - Mengubah status ketersediaan tidak mengubah `moderation_status` dan tidak memicu peninjauan ulang admin.
  - Security Rules mengizinkan perubahan jika hanya field `status`, `sold_at`, dan `updated_at` yang berubah, sementara `moderation_status` tetap sama dengan nilai sebelumnya.
  - Produk berstatus `sold` atau `hidden` otomatis ditarik dari katalog publik, namun tetap dapat dilihat oleh pemilik di menu "Produk Saya".
  - Saat ditandai `sold`, field `sold_at` otomatis terisi timestamp.

#### FR-IMAGE-001 — Upload foto produk ke Firebase Storage
- **Aktor:** User · **Prioritas:** Must
- **Acceptance criteria:**
  - Sumber gambar: kamera atau galeri perangkat; minimal 1 dan maksimal 5 foto per produk.
  - Format yang diizinkan: JPEG, PNG, dan WebP.
  - Kompresi sisi client sebelum upload untuk menghemat bandwidth (target file ≤ 2 MB).
  - Batas keras sisi server pada Firebase Storage Security Rules: ukuran file maksimal 5 MB (`request.resource.size <= 5 * 1024 * 1024`) dan MIME type valid (`request.resource.contentType.matches('image/(jpeg|png|webp)')`).
  - Path penyimpanan: `product_images/{seller_id}/{product_id}/{image_id}.{ext}`. Storage Security Rules memastikan user hanya dapat menulis ke folder dengan prefix `{seller_id}` yang sama dengan UID autentikasi aktifnya.
  - Foto urutan pertama (`sort_order: 0`) menjadi gambar sampul utama (*cover thumbnail*).

#### FR-WA-001 — Hubungi penjual via WhatsApp
- **Aktor:** User · **Prioritas:** Must
- **Deskripsi:** Tombol untuk membuka aplikasi WhatsApp langsung ke nomor penjual dengan pesan pembuka otomatis.
- **Acceptance criteria:**
  - Guest yang menekan tombol "Hubungi Penjual" diarahkan untuk login terlebih dahulu. Nomor WhatsApp penjual **tidak boleh** dikirim ke guest.
  - Nomor WhatsApp diambil dari koleksi terproteksi `/seller_contacts/{seller_id}` yang hanya dapat dibaca oleh pengguna login aktif (`request.auth != null && isActiveUser()`).
  - Format tautan eksternal menggunakan URL standar: `https://wa.me/<nomor>?text=<pesan_terenkripsi>`.
  - Pesan otomatis memuat judul barang dan harga yang sudah disanitasi.
  - Jika aplikasi WhatsApp tidak terpasang, tautan fallback dibuka di browser perangkat atau menampilkan pesan ramah tanpa crash.
  - Tombol WhatsApp disembunyikan/dinonaktifkan jika pengguna membuka produk miliknya sendiri.

#### FR-MYPROD-001 — Produk Saya
- **Aktor:** User · **Prioritas:** Must
- **Acceptance criteria:**
  - Menampilkan seluruh produk milik pengguna terlepas dari status moderasi dan ketersediaannya.
  - Filter tab: Semua, Tersedia, Terjual, Disembunyikan.
  - Menampilkan badge status moderasi: *Menunggu*, *Disetujui*, *Ditolak*, atau *Ditangguhkan*.
  - Menampilkan alasan penolakan/penangguhan dari admin jika ada, agar penjual dapat melakukan perbaikan.
  - Aksi cepat: edit produk, tandai terjual/tersedia, dan hapus.

#### FR-REPORT-001 — Laporkan produk atau pengguna
- **Aktor:** User · **Prioritas:** Must
- **Acceptance criteria:**
  - Dari halaman detail produk, pengguna yang login dapat melaporkan produk atau penjual dengan memilih alasan baku (`spam`, `fraud`, `prohibited_item`, `inappropriate_content`, `wrong_info`, `other`) dan keterangan tambahan opsional ≤ 500 karakter.
  - Laporan disimpan ke koleksi Firestore `/reports` dengan status awal `pending`.
  - Pengguna tidak dapat melaporkan produk atau akun miliknya sendiri.
  - Security Rules memastikan pelapor hanya dapat membaca laporannya sendiri (`request.auth.uid == resource.data.reporter_id`), sedangkan admin dapat membaca seluruh laporan.

---

### C.4 Navigasi dan State

#### FR-NAV-001 — Navigasi aplikasi
- **Aktor:** Guest, User, Admin · **Prioritas:** Must
- **Acceptance criteria:**
  - Menggunakan bottom navigation terstruktur untuk user: Beranda, Jelajah, Jual, Produk Saya, dan Profil.
  - Area admin memiliki shell navigasi terpisah: Dashboard, Produk, Laporan, Pengguna, dan Kategori.
  - Penanganan tombol *Back* Android yang konsisten tanpa keluar aplikasi secara tidak sengaja.

#### FR-NAV-002 — State penanganan data (Loading, Error, Empty, Offline)
- **Aktor:** Semua · **Prioritas:** Must
- **Acceptance criteria:**
  - Setiap layar yang memuat data menyediakan 4 state: *loading* (shimmer/skeleton), *error* (dengan pesan ramah dan tombol coba lagi), *empty state* (ilustrasi dan pesan informatif), dan *offline state*.
  - Cloud Firestore offline persistence diaktifkan secara default pada Android SDK sehingga pengguna tetap dapat melihat data yang sudah pernah di-cache saat koneksi terputus.

---

### C.5 Fitur Admin

Semua fungsi admin dijalankan dari dalam aplikasi Flutter yang sama menggunakan akun yang memiliki atribut `role == 'admin'` pada dokumen Firestore `/profiles/{uid}`.

#### FR-ADM-001 — Login dan otorisasi admin
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:** Menggunakan form login yang sama; sistem memvalidasi role dari Firestore; jika bukan admin, akses ke area admin ditolak keras oleh UI dan Firebase Security Rules.

#### FR-ADM-002 — Dashboard statistik sederhana
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:**
  - Menampilkan ringkasan metrik: total produk menunggu moderasi (`pending`), total produk aktif (`approved`), total pengguna aktif, dan total laporan yang belum ditangani (`pending`).
  - Menggunakan query Firestore aggregation (`count()`) yang hemat kuota pembacaan pada Spark Plan (1 agregasi `count()` hanya dihitung 1 read per 1.000 dokumen index).

#### FR-ADM-003 — Daftar seluruh produk (Manajemen Produk)
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:** Menampilkan seluruh produk dari semua pengguna dengan filter status moderasi (`pending`, `approved`, `rejected`, `suspended`), filter kategori, dan pencarian. Mendukung pagination cursor.

#### FR-ADM-004 — Moderasi produk
- **Aktor:** Admin · **Prioritas:** Must
- **Deskripsi:** Aksi moderasi: **Approve**, **Reject** (wajib mengisi alasan), **Suspend** (wajib mengisi alasan), **Restore**, dan **Delete** (penghapusan darurat konten terlarang).
- **Transisi moderasi:**
  - `pending` → `approved` atau `rejected`.
  - `approved` → `suspended`.
  - `suspended` → `approved` (*restore*).
  - `rejected` → `approved` (setelah peninjauan ulang).
  - Status apa pun → `delete` (hapus dokumen dan gambar).
- **Acceptance criteria:**
  - Aksi moderasi menggunakan operasi **Firestore WriteBatch** yang secara atomik:
    1. Memperbarui dokumen produk: `moderation_status`, `moderated_by: admin.uid`, `moderated_at: request.time`, dan `moderation_reason`.
    2. Menulis catatan riwayat ke koleksi `/admin_logs`.
  - Security Rules memvalidasi bahwa hanya pengguna dengan `isAdmin() == true` yang diizinkan memperbarui field moderasi dan menulis ke `/admin_logs`.
  - Approve ditolak jika produk tidak memiliki foto.

#### FR-ADM-005 — Daftar pengguna
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:** Menampilkan daftar profil pengguna (`/profiles`) dengan nama, email, role, status akun (`active` / `suspended`), dan tanggal pendaftaran. Dilengkapi fitur pencarian nama dan pagination.

#### FR-ADM-006 — Suspend dan reaktivasi akun pengguna
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:**
  - Admin dapat mengubah `account_status` pengguna menjadi `suspended` (wajib mencantumkan alasan) atau `active`.
  - Operasi dijalankan via WriteBatch bersama penulisan riwayat ke `/admin_logs`.
  - Admin **dilarang keras** men-suspend akunnya sendiri atau sesama admin (Security Rules menolak modifikasi jika `targetUserId == request.auth.uid` atau target memiliki `role == 'admin'`).
  - Akun yang di-suspend otomatis kehilangan hak menulis produk, mengirim laporan, dan produknya ditarik dari katalog publik oleh Security Rules.

#### FR-ADM-007 — CRUD Kategori
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:** Tambah, edit (nama, slug, urutan, status aktif), dan nonaktifkan kategori di koleksi `/categories`. Hanya admin yang memiliki izin tulis di Security Rules. Kategori yang sudah digunakan produk tidak boleh dihapus secara fisik, melainkan dinonaktifkan (`is_active: false`).

#### FR-ADM-008 — Penanganan laporan (Reports)
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:** Menampilkan antrean laporan dengan status `pending`. Admin dapat mengubah status laporan menjadi `reviewed`, `resolved`, atau `dismissed` disertai catatan penyelesaian (*resolution note*). Admin dapat langsung mengambil tindakan moderasi produk atau suspend pengguna dari halaman detail laporan.

#### FR-ADM-009 — Logout admin
- **Aktor:** Admin · **Prioritas:** Must
- **Acceptance criteria:** Memanggil `FirebaseAuth.instance.signOut()`, menghapus seluruh state sesi admin di memory, dan kembali ke halaman login.

#### FR-ADM-010 — Melihat audit log admin
- **Aktor:** Admin · **Prioritas:** Could
- **Acceptance criteria:** Menampilkan daftar riwayat aktivitas moderasi dari koleksi `/admin_logs` secara *read-only* terurut dari yang terbaru. Tidak ada tombol edit atau hapus (koleksi bersifat *append-only* di Security Rules).

---

## D. Non-Functional Requirements

### D.1 Security (Prinsip Zero-Trust & Least Privilege)

| ID | Requirement | Spesifikasi & Verifikasi |
|---|---|---|
| NFR-SEC-001 | Firebase Security Rules aktif pada Cloud Firestore dan Cloud Storage | Konfigurasi default deny (`allow read, write: if false;`). Setiap koleksi memiliki rules eksplisit berbasis autentikasi, status aktif, dan ownership. Verifikasi via Firebase Local Emulator Suite. |
| NFR-SEC-002 | Tidak ada secret, private key, atau credentials server di aplikasi client | File konfigurasi client (`google-services.json` dan `firebase_options.dart`) hanya berisi identifier publik client Firebase. Kredensial Firebase Admin SDK atau service account **dilarang ada** di aplikasi client atau repository Git. |
| NFR-SEC-003 | Otorisasi dan role ditentukan oleh database di backend, bukan client | Otorisasi admin diverifikasi melalui Security Rules menggunakan helper function `isAdmin()` yang memeriksa isi dokumen `/profiles/$(request.auth.uid)`. Client tidak dapat menetapkan custom claim atau role sendiri. |
| NFR-SEC-004 | Setiap tindakan admin tercatat secara atomik di `/admin_logs` | Operasi moderasi, suspend user, dan kelola kategori wajib ditulis bersamaan dengan audit log melalui Firestore `WriteBatch`. |
| NFR-SEC-005 | Proteksi upload Firebase Storage | Storage Security Rules membatasi ukuran file maksimal 5 MB, memvalidasi MIME type (`image/jpeg`, `image/png`, `image/webp`), dan membatasi path tulis hanya pada folder milik user yang bersangkutan (`product_images/$(request.auth.uid)/...`). |
| NFR-SEC-006 | Validasi input berlapis (Client & Security Rules) | Validasi UX di Flutter dan validasi integritas data (tipe data, batas karakter teks, rentang harga, enum baku) di Firestore Security Rules. |
| NFR-SEC-007 | Proteksi privasi nomor kontak WhatsApp | Nomor WhatsApp dipisahkan ke koleksi `/seller_contacts/{uid}` dan dilindungi oleh Security Rules sehingga tidak dapat dibaca oleh unauthenticated guest maupun web scraper. |
| NFR-SEC-008 | Build Android release yang aman | Build release menonaktifkan mode debug (`android:debuggable="false"`), menonaktifkan auto-backup Android untuk file sesi sensitif, dan mengunci konfigurasi jaringan. |

### D.2 Performance, Reliability, dan Batasan Spark Plan

| ID | Kategori | Batasan & Sasaran Verifikasi |
|---|---|---|
| NFR-PERF-001 | Efisiensi Kuota Firestore Spark | Mematuhi batas gratis Spark Plan: maksimal 50.000 reads/hari, 20.000 writes/hari, 20.000 deletes/hari, dan 1 GiB total storage. Menghindari full-collection scans melalui indeks komposit, denormalisasi data terukur (menyimpan `images` dan `seller_name` pada dokumen produk), serta pagination 20 item per page. |
| NFR-PERF-002 | Efisiensi Kuota Storage Spark | Mematuhi batas gratis Firebase Storage: batas transfer download 1 GB/hari dan penyimpanan 5 GB. Gambar dikompresi di client sebelum diunggah (target ≤ 2 MB per foto) dan menggunakan `cached_network_image` untuk mencegah re-download gambar yang sama. |
| NFR-PERF-003 | Waktu Muat UI (Latency) | Halaman beranda dan 20 item katalog pertama tampil ≤ 2 detik pada koneksi 4G standar. Gambar dimuat secara bertahap (*lazy loading*). |
| NFR-REL-001 | Offline Resilience & Reliability | Cloud Firestore offline persistence diaktifkan untuk caching data lokal otomatis saat jaringan tidak stabil; aplikasi tidak boleh crash saat offline. Crash-free session target ≥ 99%. |
| NFR-MNT-001 | Maintainability & Clean Code | Analisis statis `flutter analyze` bersih (0 error, 0 warning); kode mengikuti panduan di `AI.md`; aturan Security Rules dan Indeks Firestore tersimpan rapi dalam berkas konfigurasi repository (`firestore.rules`, `storage.rules`, `firestore.indexes.json`). |
| NFR-COMP-001 | Kompatibilitas Android | Target sistem operasi Android: minimal SDK versi 21 (Android 5.0 Lollipop) atau mengikuti default Flutter stabil; target SDK memenuhi standar Google Play Store terkini (API 34/35). |
| NFR-PLAY-001 | Kesiapan Google Play Store | Menyediakan tautan Kebijakan Privasi yang valid di web publik dan di dalam aplikasi, formulir Google Play Data Safety diisi akurat, serta mekanisme pelaporan konten dan penghapusan akun tersedia penuh. |

---

## E. User Flow

### E.1 Registrasi dan Login Pengguna
1. Guest membuka aplikasi Loopin → diarahkan ke Beranda publik (dapat melihat produk publik).
2. Guest menekan tombol **Daftar** → mengisi email, kata sandi, nama lengkap → mencentang persetujuan Kebijakan Privasi → menekan tombol Daftar.
3. Firebase Auth membuat akun kredensial → aplikasi membuat dokumen profil `/profiles/{uid}` di Firestore dengan status aktif dan role `user`.
4. Jika login: Pengguna memasukkan email dan password → Firebase Auth memvalidasi sesi → sistem memuat dokumen `/profiles/{uid}` → pengguna diarahkan ke Beranda User.
5. Skenario alternatif: kredensial salah → pesan kesalahan generik; akun terblokir (`suspended`) → sesi dibatalkan + notifikasi akun ditangguhkan; gagal jaringan → pesan error dengan opsi coba lagi.

### E.2 Pengalihan Berdasarkan Role (Role-based Routing)
1. Setelah sesi login aktif atau aplikasi dibuka kembali, listener auth state Firebase mendeteksi sesi pengguna.
2. Aplikasi membaca dokumen `/profiles/{uid}`:
   - Jika `account_status == 'suspended'` → panggil `signOut()` dan tampilkan pesan pemblokiran.
   - Jika `role == 'admin'` → arahkan ke area Admin Dashboard.
   - Jika `role == 'user'` → arahkan ke Beranda User.
3. Rute terproteksi dijaga oleh GoRouter redirect di client dan divalidasi mutlak oleh Firebase Security Rules di backend.

### E.3 Pencarian dan Penjelajahan Katalog
1. Dari tab Beranda atau Jelajah, pengguna mengetik kata kunci pencarian.
2. Aplikasi melakukan query Firestore dengan debounce 400 ms pada field `search_keywords` atau awalan judul.
3. Pengguna membuka sheet Filter: memilih kategori, ukuran pakaian, dan rentang harga → menekan **Terapkan**.
4. Hasil query ditampilkan dalam grid 20 item per halaman; pengguna melakukan scroll ke bawah untuk memuat 20 item berikutnya (*cursor-based pagination*).
5. Jika hasil kosong → menampilkan *empty state* dengan tombol reset filter.

### E.4 Melihat Detail Produk dan Menghubungi Penjual
1. Pengguna mengetuk kartu produk di katalog → halaman Detail Produk terbuka menampilkan galeri foto, deskripsi, kondisi, dan nama penjual.
2. Pengguna mengetuk tombol **Hubungi Penjual (WhatsApp)**:
   - Jika status pengguna masih Guest → diarahkan ke halaman login terlebih dahulu, lalu dikembalikan ke halaman produk tersebut.
   - Jika pengguna sudah login dan aktif → aplikasi mengambil nomor kontak dari `/seller_contacts/{seller_id}`.
   - Aplikasi membentuk URL WhatsApp standar `https://wa.me/<nomor>?text=<pesan>` menggunakan pustaka `url_launcher`.
   - Aplikasi WhatsApp terbuka dengan pesan pra-isi yang menyebutkan judul barang dan harga.
3. Seluruh negosiasi, pembayaran, dan kesepakatan pengiriman berlangsung langsung antar-pengguna di luar platform Loopin.

### E.5 Menambahkan Produk Baru
1. Penjual membuka tab **Jual**:
   - Jika nomor WhatsApp di profil masih kosong → diarahkan mengisi nomor WhatsApp di profil terlebih dahulu.
2. Penjual mengisi formulir produk (judul, kategori, ukuran, kondisi, catatan minus, harga, deskripsi) dan memilih 1–5 lembar foto dari kamera/galeri.
3. Aplikasi melakukan validasi lokal, mengompresi foto, dan menampilkan progres unggah.
4. Aplikasi mengunggah foto ke Firebase Storage (`product_images/{seller_id}/{product_id}/{image_id}.{ext}`).
5. Aplikasi menyimpan dokumen produk ke Firestore dengan status `available` dan `moderation_status: 'pending'`.
6. Notifikasi sukses muncul: "Produk berhasil diunggah dan sedang menunggu persetujuan admin." Produk tampil di tab "Produk Saya" dengan badge *Menunggu*.

### E.6 Mengedit dan Mengubah Status Produk
1. Penjual membuka menu **Produk Saya** → memilih salah satu produk.
2. **Edit Konten:** Penjual mengubah judul, harga, atau foto → muncul dialog konfirmasi bahwa produk akan ditinjau ulang oleh admin → simpan → dokumen terupdate dengan `moderation_status` kembali ke `pending`.
3. **Tandai Terjual:** Penjual menekan tombol "Tandai Terjual" → status ketersediaan berubah menjadi `sold` → produk otomatis tidak tampil lagi di katalog publik (status moderasi tidak berubah).
4. **Hapus Produk:** Penjual menekan "Hapus Produk" → konfirmasi → dokumen produk di Firestore dan file foto di Storage dihapus permanen.

### E.7 Moderasi Konten oleh Admin
1. Admin membuka aplikasi Loopin → login dengan akun admin → masuk ke Admin Dashboard.
2. Membuka menu **Antrean Moderasi** (`moderation_status == 'pending'`).
3. Membuka detail produk yang akan ditinjau → memeriksa foto dan kepatuhan deskripsi:
   - **Setujui (Approve):** status produk berubah menjadi `approved` → produk langsung tayang di katalog publik.
   - **Tolak (Reject):** admin memasukkan alasan penolakan → status berubah menjadi `rejected` → penjual melihat alasan penolakan di menu Produk Saya.
   - **Tangguhkan (Suspend):** untuk produk tayang yang bermasalah → ditarik dari publik dengan alasan penangguhan.
4. Setiap aksi moderasi dieksekusi via Firestore WriteBatch dan otomatis mencatat riwayat ke `/admin_logs`.

### E.8 Pengelolaan Pengguna dan Laporan oleh Admin
1. **Pengguna:** Admin membuka menu Pengguna → melihat daftar user → dapat melakukan *Suspend* akun (disertai alasan) atau melakukan *Reaktivasi*.
2. **Laporan:** Admin membuka menu Laporan → memeriksa aduan pengguna → menindaklanjuti dengan menangguhkan produk atau pengguna terkait → mengubah status laporan menjadi `resolved` atau `dismissed`.

---

## F. Cloud Firestore Database Design

Cloud Firestore adalah database dokumen NoSQL utama untuk Loopin pada Firebase Spark Plan. Desain database di bawah ini dioptimalkan khusus untuk efisiensi kuota pembacaan/penulisan (*read/write quota*) serta keamanan berbasis Security Rules.

### F.1 Koleksi dan Skema Dokumen

#### 1. Koleksi `profiles`
Path: `/profiles/{uid}` (Document ID = Firebase Auth UID)

| Field | Tipe | Keterangan & Aturan Validasi |
|---|---|---|
| `full_name` | string | Wajib, panjang 2–60 karakter |
| `email` | string | Wajib, disalin dari Firebase Auth untuk keperluan administrasi admin |
| `city` | string / null | Opsional, kota penjual, panjang ≤ 60 karakter |
| `role` | string | Wajib, nilai baku: `'user'` atau `'admin'` (default: `'user'`) |
| `account_status` | string | Wajib, nilai baku: `'active'` atau `'suspended'` (default: `'active'`) |
| `status_reason` | string / null | Alasan pemblokiran akun jika di-suspend, panjang ≤ 500 karakter |
| `status_changed_by` | string / null | UID admin yang mengubah status akun |
| `status_changed_at` | timestamp / null | Waktu pengubahan status akun |
| `created_at` | timestamp | Waktu pembuatan dokumen (`request.time`) |
| `updated_at` | timestamp | Waktu pembaruan terakhir (`request.time`) |

#### 2. Koleksi `seller_contacts` (Proteksi Privasi Kontak)
Path: `/seller_contacts/{uid}` (Document ID = Firebase Auth UID)
> [!NOTE]
> Dipisahkan dari dokumen `profiles` agar nomor WhatsApp tidak bocor kepada guest atau web scraper saat menampilkan profil publik penjual.

| Field | Tipe | Keterangan & Aturan Validasi |
|---|---|---|
| `whatsapp_number` | string | Wajib, format digit internasional tanpa tanda `+`, contoh: `"6281234567890"` (regex: `^[1-9][0-9]{7,14}$`) |
| `updated_at` | timestamp | Waktu pembaruan terakhir |

#### 3. Koleksi `categories`
Path: `/categories/{categoryId}` (Document ID = random string atau slug)

| Field | Tipe | Keterangan & Aturan Validasi |
|---|---|---|
| `name` | string | Wajib, nama kategori (contoh: "Atasan", "Bawahan"), panjang 2–40 karakter |
| `slug` | string | Wajib, unik, huruf kecil, angka, tanda strip (contoh: `"atasan"`) |
| `sort_order` | number (integer) | Urutan tampilan di antarmuka aplikasi |
| `is_active` | boolean | Status aktif kategori (default: `true`) |
| `created_at` | timestamp | Waktu pembuatan |
| `updated_at` | timestamp | Waktu pembaruan |

Data awal kategori baku (*seed data*): **Atasan**, **Bawahan**, **Dress**, **Outerwear**, **Hijab**, **Aksesori** (DD-22).

#### 4. Koleksi `products`
Path: `/products/{productId}` (Document ID = auto-generated UUID/ID)

| Field | Tipe | Keterangan & Aturan Validasi |
|---|---|---|
| `seller_id` | string | Wajib, UID penjual pemilik barang (relasi ke `profiles/{uid}`) |
| `seller_name` | string | Didenormalisasi dari profil penjual untuk memangkas pembacaan ekstra |
| `seller_city` | string / null | Didenormalisasi dari profil penjual untuk tampilan katalog |
| `category_id` | string | Wajib, ID kategori terkait |
| `category_name` | string | Didenormalisasi dari nama kategori |
| `title` | string | Wajib, judul barang, panjang 3–80 karakter |
| `search_keywords` | array of strings | Array token kata kunci huruf kecil dari judul untuk pencarian efisien |
| `description` | string | Wajib, deskripsi detail pakaian, panjang 10–1000 karakter |
| `price` | number (integer) | Wajib, harga dalam Rupiah utuh: 1.000 s.d. 100.000.000 |
| `size` | string | Wajib, enum baku: `'xs'`, `'s'`, `'m'`, `'l'`, `'xl'`, `'xxl'`, `'xxxl'`, `'all_size'`, `'other'` |
| `size_note` | string / null | Catatan tambahan ukuran (opsional, maks. 50 karakter) |
| `condition` | string | Wajib, enum baku: `'like_new'`, `'good'`, `'fair'` |
| `condition_note` | string / null | Catatan minus/cacat pemakaian (opsional, maks. 300 karakter) |
| `status` | string | Status ketersediaan (diatur penjual): `'available'`, `'sold'`, `'hidden'` |
| `moderation_status` | string | Status moderasi (diatur admin): `'pending'`, `'approved'`, `'rejected'`, `'suspended'` |
| `moderation_reason` | string / null | Alasan penolakan atau penangguhan oleh admin (maks. 500 karakter) |
| `moderated_by` | string / null | UID admin yang memoderasi |
| `moderated_at` | timestamp / null | Waktu aksi moderasi |
| `sold_at` | timestamp / null | Waktu produk ditandai terjual |
| `images` | array of maps | 1 s.d. 5 objek gambar: `[{ storage_path: string, download_url: string, sort_order: number }]` |
| `created_at` | timestamp | Waktu listing dibuat |
| `updated_at` | timestamp | Waktu listing diperbarui |

> [!TIP]
> **Optimasi Denormalisasi Foto:** Pada database relasional PostgreSQL sebelumnya, gambar disimpan dalam tabel terpisah `product_images`. Pada Cloud Firestore, menyimpan array gambar langsung di dalam dokumen `products` menghemat 50% kuota pembacaan (*document reads*), sehingga 20 item produk dalam katalog hanya memakan 20 reads, bukan 40 reads.

#### 5. Koleksi `reports`
Path: `/reports/{reportId}` (Document ID = auto-generated ID)

| Field | Tipe | Keterangan & Aturan Validasi |
|---|---|---|
| `reporter_id` | string | Wajib, UID pelapor |
| `target_type` | string | Wajib, enum: `'product'` atau `'user'` |
| `product_id` | string / null | ID produk yang dilaporkan (jika target produk) |
| `reported_user_id` | string / null | UID penjual yang dilaporkan (jika target pengguna) |
| `target_label` | string | Snapshot nama produk atau nama penjual saat dilaporkan |
| `reason` | string | Enum baku: `'spam'`, `'fraud'`, `'prohibited_item'`, `'inappropriate_content'`, `'wrong_info'`, `'other'` |
| `description` | string / null | Keterangan rincian laporan (maks. 500 karakter) |
| `status` | string | Status penanganan: `'pending'`, `'reviewed'`, `'resolved'`, `'dismissed'` |
| `handled_by` | string / null | UID admin yang menangani |
| `handled_at` | timestamp / null | Waktu penanganan laporan |
| `resolution_note` | string / null | Catatan tindakan penyelesaian dari admin (maks. 500 karakter) |
| `created_at` | timestamp | Waktu pengiriman laporan |
| `updated_at` | timestamp | Waktu pembaruan status laporan |

#### 6. Koleksi `admin_logs`
Path: `/admin_logs/{logId}` (Document ID = auto-generated ID)

| Field | Tipe | Keterangan & Aturan Validasi |
|---|---|---|
| `admin_id` | string | Wajib, UID admin pelaksana aksi |
| `action` | string | Wajib, aksi baku: `'product.approve'`, `'product.reject'`, `'product.suspend'`, `'product.restore'`, `'product.delete'`, `'user.suspend'`, `'user.reactivate'`, `'category.create'`, `'category.update'`, `'category.delete'`, `'report.review'`, `'report.resolve'`, `'report.dismiss'` |
| `target_type` | string | Tipe entitas: `'product'`, `'user'`, `'category'`, `'report'` |
| `target_id` | string | ID dari entitas target |
| `details` | map | Metadata rincian aksi (alasan, nilai sebelum/sesudah). **Dilarang memuat password atau token**. |
| `created_at` | timestamp | Waktu pencatatan log (`request.time`) |

> [!IMPORTANT]
> Koleksi `admin_logs` bersifat *append-only*. Aturan Security Rules melarang operasi `update` dan `delete` dari client mana pun terhadap koleksi ini.

### F.2 Kebutuhan Indeks Komposit (`firestore.indexes.json`)

Firestore memerlukan indeks komposit untuk query yang menggabungkan beberapa filter persamaan/ketidaksamaan dan pengurutan:
1. **Katalog Publik Terbaru:**
   - Collection: `products`
   - Fields: `status` (ASC), `moderation_status` (ASC), `created_at` (DESC)
2. **Katalog Publik Filter Kategori + Terbaru:**
   - Collection: `products`
   - Fields: `category_id` (ASC), `status` (ASC), `moderation_status` (ASC), `created_at` (DESC)
3. **Katalog Publik Filter Harga Terendah / Tertinggi:**
   - Collection: `products`
   - Fields: `status` (ASC), `moderation_status` (ASC), `price` (ASC / DESC)
4. **Produk Saya:**
   - Collection: `products`
   - Fields: `seller_id` (ASC), `created_at` (DESC)
5. **Antrean Moderasi Admin:**
   - Collection: `products`
   - Fields: `moderation_status` (ASC), `created_at` (ASC)
6. **Antrean Laporan Admin:**
   - Collection: `reports`
   - Fields: `status` (ASC), `created_at` (DESC)

---

## G. Firebase Security Design

Arsitektur keamanan Loopin sepenuhnya bergantung pada **Firebase Security Rules** di Cloud Firestore dan Firebase Cloud Storage sebagai pembatas keamanan utama (*security boundary*).

### G.1 Prinsip Desain Keamanan
1. **Default Deny:** Seluruh akses baca dan tulis ditutup secara default (`allow read, write: if false;`), kemudian dibuka secara eksplisit sesuai prinsip hak akses terkecil (*least privilege*).
2. **Otorisasi Berbasis Server:** Pemeriksaan role dilakukan oleh fungsi helper di Security Rules dengan membaca dokumen `/profiles/$(request.auth.uid)`. Status role di sisi client hanya digunakan untuk kenyamanan UX rute antarmuka.
3. **Pemisahan Status Ketersediaan dan Moderasi (DD-02):** Penjual hanya berhak mengubah `status` ketersediaan (`available`, `sold`, `hidden`). Penjual **dilarang keras** mengubah `moderation_status` menjadi selain `pending`.
4. **Perlindungan Data Sensitif:** Kontak WhatsApp disimpan dalam koleksi terpisah `/seller_contacts` yang mewajibkan autentikasi aktif pengguna, mencegah kebocoran kontak kepada guest atau bot scraper.
5. **Tanpa Secret di Client:** Client hanya menggunakan identifier proyek Firebase bawaan. Kredensial administratif tidak boleh berada di aplikasi Flutter.

### G.2 Spesifikasi Cloud Firestore Security Rules (`firestore.rules`)

Struktur fungsi helper dan aturan utama yang wajib diimplementasikan:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }

    function getUserProfile() {
      return get(/databases/$(database)/documents/profiles/$(request.auth.uid)).data;
    }

    function isActiveUser() {
      return isAuthenticated() && getUserProfile().account_status == 'active';
    }

    function isAdmin() {
      return isAuthenticated() && getUserProfile().role == 'admin' && getUserProfile().account_status == 'active';
    }

    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }

    // 1. Koleksi Profiles
    match /profiles/{userId} {
      allow read: if isAuthenticated();
      // User baru hanya boleh membuat profil dengan role 'user' dan status 'active'
      allow create: if isOwner(userId)
                    && request.resource.data.role == 'user'
                    && request.resource.data.account_status == 'active';
      // User hanya boleh mengubah nama, kota, dan waktu perbaruan miliknya
      allow update: if (isOwner(userId)
                        && isActiveUser()
                        && !request.resource.data.diff(resource.data).affectedKeys().hasAny(['role', 'account_status', 'status_reason', 'status_changed_by', 'status_changed_at']))
                    || (isAdmin() && request.auth.uid != userId && resource.data.role != 'admin');
      allow delete: if false;
    }

    // 2. Koleksi Seller Contacts (Nomor WhatsApp)
    match /seller_contacts/{userId} {
      // Hanya user login aktif yang boleh membaca nomor WhatsApp penjual (mencegah scraping oleh guest)
      allow read: if isActiveUser();
      allow write: if isOwner(userId) && isActiveUser();
    }

    // 3. Koleksi Categories
    match /categories/{categoryId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    // 4. Koleksi Products
    match /products/{productId} {
      // Publik hanya bisa membaca produk yang available dan approved oleh admin
      allow read: if (resource.data.status == 'available' && resource.data.moderation_status == 'approved')
                  || (isAuthenticated() && resource.data.seller_id == request.auth.uid)
                  || isAdmin();

      // Tambah produk: wajib status pending dan seller_id sesuai UID aktif
      allow create: if isActiveUser()
                    && request.resource.data.seller_id == request.auth.uid
                    && request.resource.data.moderation_status == 'pending'
                    && request.resource.data.status == 'available'
                    && request.resource.data.images.size() >= 1
                    && request.resource.data.images.size() <= 5;

      // Edit produk oleh pemilik atau moderasi oleh admin
      allow update: if (isActiveUser() && resource.data.seller_id == request.auth.uid
                        && (
                          // Skenario A: Penjual mengubah status ketersediaan (available/sold/hidden) tanpa memicu moderasi ulang
                          (request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status', 'sold_at', 'updated_at'])
                           && request.resource.data.moderation_status == resource.data.moderation_status)
                          // Skenario B: Penjual mengubah konten -> moderation_status wajib kembali ke 'pending'
                          || (request.resource.data.moderation_status == 'pending'
                              && !request.resource.data.diff(resource.data).affectedKeys().hasAny(['seller_id', 'moderated_by', 'moderated_at']))
                        ))
                    || isAdmin();

      // Hapus produk oleh pemilik atau admin
      allow delete: if (isActiveUser() && resource.data.seller_id == request.auth.uid) || isAdmin();
    }

    // 5. Koleksi Reports
    match /reports/{reportId} {
      allow read: if (isAuthenticated() && resource.data.reporter_id == request.auth.uid) || isAdmin();
      allow create: if isActiveUser()
                    && request.resource.data.reporter_id == request.auth.uid
                    && request.resource.data.status == 'pending';
      allow update: if isAdmin();
      allow delete: if false;
    }

    // 6. Koleksi Admin Logs
    match /admin_logs/{logId} {
      allow read: if isAdmin();
      // Hanya admin yang boleh menambah log audit
      allow create: if isAdmin() && request.resource.data.admin_id == request.auth.uid;
      // Dilarang keras mengubah atau menghapus riwayat audit
      allow update, delete: if false;
    }
  }
}
```

### G.3 Spesifikasi Firebase Storage Security Rules (`storage.rules`)

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {

    match /product_images/{sellerId}/{productId}/{imageId} {
      // Foto produk dapat dibaca publik untuk keperluan katalog/thumbnail
      allow read: if true;

      // Hanya pemilik yang dapat mengunggah file foto miliknya
      allow create: if request.auth != null
                    && request.auth.uid == sellerId
                    && request.resource.size <= 5 * 1024 * 1024
                    && request.resource.contentType.matches('image/(jpeg|png|webp)');

      // File foto bersifat immutable (hindari penimpaan langsung saat moderasi)
      allow update: if false;

      // Hapus foto oleh pemilik atau admin
      allow delete: if (request.auth != null && request.auth.uid == sellerId)
                    || (request.auth != null && firestore.get(/databases/(default)/documents/profiles/$(request.auth.uid)).data.role == 'admin');
    }
  }
}
```

### G.4 Mekanisme Pembuatan Akun Admin (Admin Bootstrapping)
- Aplikasi Flutter **tidak menyediakan antarmuka atau formulir registrasi admin** (DD-08).
- Pembuatan akun admin awal dilakukan langsung oleh pemilik project di luar aplikasi melalui salah satu metode berikut:
  1. Melalui **Firebase Console**: Pengguna mendaftar secara normal di aplikasi, lalu pemilik project membuka Firestore Database di Firebase Console dan mengedit dokumen `/profiles/{uid}` pengguna tersebut dengan mengubah nilai field `role` menjadi `'admin'`.
  2. Menggunakan skrip lokal mandiri (*local administrative script*) berbasis **Firebase Admin SDK** yang dijalankan di komputer pemilik dengan kredensial *service account key*.
- Metode ini menjamin tidak ada celah eskalasi hak istimewa (*privilege escalation*) melalui aplikasi client.

---

## H. Integrasi WhatsApp

### H.1 Komponen Teknis
- Menggunakan package `url_launcher` dengan mode `LaunchMode.externalApplication`.
- Format URL standar: `https://wa.me/<nomor>?text=<pesan_terenkripsi>`.
- Untuk Android 11+ (API 30+), berkas `AndroidManifest.xml` wajib mendeklarasikan elemen `<queries>` untuk skema `https` dan paket WhatsApp agar fungsi `canLaunchUrl` bekerja akurat.

### H.2 Format dan Validasi Nomor Telepon
- Nomor disimpan di `/seller_contacts/{uid}` hanya dalam bentuk **digit angka murni** tanpa simbol `+`, spasi, tanda hubung, atau tanda kurung.
- Normalisasi input:
  - Hilangkan seluruh karakter non-digit.
  - Jika diawali dengan angka `0`, ganti otomatis menjadi kode negara Indonesia `62` (contoh: `081234567890` → `6281234567890`).
  - Jika sudah diawali `62` atau kode negara internasional lain, pertahankan.
- Validasi akhir: panjang 8 s.d. 15 digit sesuai standar internasional E.164 (regex: `^[1-9][0-9]{7,14}$`). Nomor yang tidak lolos validasi ditolak saat penyimpanan profil dan mencegah penambahan produk.

### H.3 Format Pesan Otomatis
Templat pesan terpusat:
`Halo, saya tertarik dengan "<judul_produk>" seharga Rp <harga> di Loopin. Apakah barang ini masih tersedia?`
- Judul produk dipotong maksimal 80 karakter dan dibersihkan dari karakter kontrol/baris baru.
- URL dibangun menggunakan class resmi Dart `Uri.https('wa.me', '/<nomor>', {'text': pesan})` untuk menjamin seluruh karakter spasi, emoji, dan tanda baca di-encode secara sempurna (*URL injection protection*).

### H.4 Penanganan Kesalahan (*Error Handling*)
- Jika WhatsApp tidak terpasang di perangkat pengguna, sistem menampilkan snackbar/dialog informatif bahwa WhatsApp tidak ditemukan, disertai opsi membuka via browser web atau menyalin pesan dan nomor telepon.
- Aplikasi tidak boleh mengalami crash jika intent eksternal gagal diluncurkan.

### H.5 Batasan Tanggung Jawab (Disclaimer)
- Loopin tidak bertindak sebagai pihak ketiga atau perantara pembayaran (*escrow*).
- Seluruh kesepakatan harga, metode pembayaran, pengecekan keaslian fisik barang, dan pengiriman barang disepakati langsung secara pribadi antar-pengguna via WhatsApp.
- Disclaimer penegasan ini dicantumkan pada halaman detail produk dan halaman Syarat & Ketentuan.

---

## I. Antarmuka Pengguna (UI/UX)

### I.1 Struktur Antarmuka User
- **Splash Screen:** Memuat logo Loopin dan memeriksa status sesi Firebase Auth.
- **Login:** Input email, kata sandi, tombol masuk, tautan lupa kata sandi, dan navigasi ke registrasi.
- **Registrasi:** Input nama lengkap, email, kata sandi, konfirmasi kata sandi, checkbox persetujuan syarat ketentuan.
- **Reset Kata Sandi:** Input email untuk pengiriman tautan pemulihan kata sandi.
- **Beranda (Home):** Search bar pencarian cepat, chip filter kategori aktif, carousel banner informasi, dan grid produk terbaru yang disetujui.
- **Jelajah (Katalog):** Pencarian lengkap, tombol filter lanjutan (bottom sheet), chip filter aktif, grid 2 kolom dengan infinite scrolling pagination.
- **Bottom Sheet Filter:** Pilihan kategori produk, pilihan ukuran pakaian (multiple choice chips), slider/input rentang harga, tombol Reset dan Terapkan.
- **Detail Produk:** Galeri foto swipeable, harga dengan format Rupiah tebal, badge kondisi pakaian, nama & kota penjual, deskripsi pakaian, disclaimer transaksi mandiri, tombol Hubungi Penjual (WhatsApp), dan tombol Laporkan Produk.
- **Jual / Edit Produk:** Formulir pengunggahan produk, pemilih gambar multi-foto (1–5 foto), preview thumbnail dengan kemampuan hapus/reorder, indikator progres kompresi & upload.
- **Produk Saya:** Tab filter ketersediaan (*Semua, Tersedia, Terjual, Disembunyikan*), kartu produk dengan badge status moderasi (*Menunggu, Disetujui, Ditolak, Ditangguhkan*), dan tombol aksi cepat (Edit, Tandai Terjual, Hapus).
- **Profil:** Tampilan informasi akun, formulir edit nama dan nomor WhatsApp, tautan Syarat & Ketentuan dan Kebijakan Privasi, opsi Hapus Akun, serta tombol Keluar.
- **Laporkan:** Dialog/halaman pilihan alasan pelaporan dan kolom keterangan aduan.

### I.2 Struktur Antarmuka Admin
- **Admin Dashboard:** Kartu ringkasan metrik statistik (produk pending, produk aktif, total user, laporan pending) dan pintasan navigasi cepat.
- **Moderasi Produk:** Daftar produk berstatus `pending` lengkap dengan foto dan rincian penjual; tombol aksi **Approve** dan **Reject** (dengan input alasan penolakan).
- **Manajemen Seluruh Produk:** Daftar master produk seluruh sistem dengan filter status moderasi dan status ketersediaan; aksi **Suspend** dan **Delete**.
- **Manajemen Pengguna:** Daftar profil pengguna, filter status akun, dan aksi **Suspend** akun (dengan input alasan) atau **Reaktivasi**.
- **Manajemen Kategori:** Daftar kategori, tombol tambah kategori baru, edit nama/slug/urutan, dan toggle aktif/nonaktif.
- **Manajemen Laporan:** Daftar aduan pengguna yang masuk, rincian target yang dilaporkan, dan formulir penyelesaian laporan.
- **Audit Log Admin (Could):** Daftar log aktivitas moderasi yang bersifat read-only.

---

## J. Acceptance Criteria dan Kriteria Selesai (DoD MVP)

Daftar kriteria yang wajib dipenuhi sebelum implementasi MVP dinyatakan selesai:

- [ ] Seluruh fungsionalitas prioritas Must pada bagian C berfungsi penuh sesuai spesifikasi.
- [ ] Firebase Authentication berfungsi mulus untuk registrasi, login, logout, dan reset password email.
- [ ] Dokumen profil `/profiles/{uid}` terbuat otomatis saat registrasi dengan `role: 'user'` dan `account_status: 'active'`.
- [ ] Firebase Security Rules untuk Cloud Firestore dan Firebase Cloud Storage terpasang aktif dengan prinsip *default deny*.
- [ ] Pengujian Security Rules pada Firebase Local Emulator Suite lulus untuk seluruh skenario akses role guest, user pemilik, user non-pemilik, dan admin.
- [ ] Pengguna biasa terbukti gagal mempromosikan dirinya sendiri menjadi admin atau mengubah status akun pengguna lain (teruji pada Security Rules).
- [ ] Nomor WhatsApp penjual terbukti tidak dapat diakses oleh guest dan tersimpan aman di `/seller_contacts/{uid}`.
- [ ] CRUD produk berfungsi penuh: penambahan produk baru berstatus awal `pending`, pengeditan konten produk mengembalikan status ke `pending`, dan penandaan terjual mempertahankan status moderasi.
- [ ] Pengunggahan foto produk ke Firebase Storage mematuhi batas ukuran ≤ 5 MB dan tipe MIME `image/(jpeg|png|webp)` yang divalidasi oleh Storage Security Rules.
- [ ] Integrasi pembukaan WhatsApp berfungsi dengan encoding URL yang aman dan sanitasi nomor telepon yang akurat.
- [ ] Seluruh aksi moderasi admin (approve, reject, suspend, kategori, laporan) terekam secara atomik di `/admin_logs` menggunakan Firestore WriteBatch.
- [ ] Keempat state UI (Loading, Error dengan retry, Empty State, dan Offline) terimplementasi dengan baik pada seluruh layar utama.
- [ ] Perintah statis `dart format --output=none --set-exit-if-changed .` dan `flutter analyze` exit dengan kode 0 tanpa error atau warning.
- [ ] Tidak ada secret, private key, atau file service account kredensial di dalam source code, aset, maupun riwayat Git.
- [ ] Seluruh berkas aturan backend (`firestore.rules`, `storage.rules`, `firestore.indexes.json`) tersimpan terstruktur dalam repository.

---

## K. Out of Scope (MVP & Batasan Spark Plan)

Fitur-fitur berikut **tidak termasuk** dalam lingkup MVP dan tidak boleh ditambahkan oleh AI agent tanpa persetujuan eksplisit pemilik project:

1. **Fitur Transaksi & Finansial:**
   - Payment gateway, dompet digital, rekening bersama (*escrow*), atau sistem checkout internal aplikasi.
   - Tabel/koleksi pesanan (`orders`), keranjang (`carts`), atau pembayaran (`payments`).
   - Perhitungan otomatis ongkos kirim dan integrasi kurir ekspedisi.
2. **Fitur Komunikasi & Notifikasi:**
   - Fitur chat internal antar-pengguna di dalam aplikasi (komunikasi dialihkan ke WhatsApp).
   - Notifikasi push (FCM) dan email transaksional otomatis.
3. **Fitur Interaksi Sosial:**
   - Fitur ulasan, bintang, rating, dan reputasi penjual.
   - Wishlist/favorit produk, sistem bookmark, dan follow penjual.
4. **Fitur Tambahan Platform:**
   - Aplikasi platform web, iOS, atau desktop.
   - Login sosial pihak ketiga (Google Sign-In, Apple Sign-In) atau autentikasi via SMS OTP.
   - Algoritma rekomendasi bertenaga AI atau sistem feed terpersonalisasi.
5. **Keterbatasan Terkait Firebase Spark Plan:**
   - **Cloud Functions:** Dilarang mengasumsikan keberadaan Cloud Functions atau Background Triggers karena memerlukan upgrade ke paket berbayar Blaze.
   - **Layanan Pencarian Berbayar:** Tidak menggunakan layanan pencarian berbayar pihak ketiga (Algolia, Typesense Cloud, Elastic). Pencarian hanya memanfaatkan kapabilitas bawaan Cloud Firestore (`search_keywords`).
   - **Firebase Extensions Berbayar:** Tidak menggunakan ekstensi yang memerlukan aktivasi Cloud Functions atau billing Google Cloud.

---

## L. Keputusan Desain, Asumsi, dan Open Questions

### L.1 Keputusan Desain (Design Decisions)

| ID | Keputusan Desain | Rasional / Alasan |
|---|---|---|
| DD-01 | Pra-moderasi produk: produk baru wajib berstatus `pending`; hanya produk `approved` + `available` yang tampil publik | Menjaga kualitas barang preloved dan menekan peredaran barang ilegal/penipuan |
| DD-02 | Pemisahan status ketersediaan (`status`) dan moderasi (`moderation_status`) | Menghindari tumpang tindih kendali antara penjual (ketersediaan) dan admin (kelayakan konten) |
| DD-03 | Pengeditan konten fisik produk mengembalikan moderasi ke `pending` | Mencegah celah manipulasi produk yang sudah disetujui lalu diubah menjadi barang terlarang |
| DD-04 | Guest dapat menjelajah katalog; nomor WhatsApp penjual memerlukan login aktif | Menurunkan friksi eksplorasi pembeli sembari melindungi nomor kontak penjual dari bot scraping |
| DD-05 | Aksi admin dieksekusi via Firestore WriteBatch dan tervalidasi oleh fungsi `isAdmin()` di Security Rules | Menjamin integritas audit log dan perubahan data atomik tanpa memerlukan backend kustom |
| DD-06 | State management Riverpod dan routing GoRouter | Standar arsitektur Flutter yang deklaratif, modular, dan mudah diuji |
| DD-07 | Foto produk di Firebase Storage dapat dibaca publik dengan path terstruktur dan file immutable | Performa optimal untuk memuat foto di katalog tanpa beban query token berulang |
| DD-08 | Akun admin dibuat/ditetapkan manual di Firebase Console atau via skrip lokal Admin SDK di luar aplikasi | Menutup total risiko eskalasi hak istimewa admin melalui eksploitasi endpoint client |
| DD-09 | Akun admin khusus untuk keperluan moderasi (tidak menjual atau membeli) | Menyederhanakan matriks hak akses dan mencegah konflik kepentingan |
| DD-10 | Status akun `account_status` (`active`/`suspended`) terpisah dari atribut `role` | Memudahkan penonaktifan akun bermasalah tanpa menghapus identitas profil |
| DD-11 | Penghapusan produk bersifat permanen; laporan menyimpan snapshot label target | Menjaga basis data tetap bersih sembari mempertahankan konteks histori laporan lama |
| DD-12 | Produk terjual (`sold`) atau tersembunyi (`hidden`) ditarik dari katalog publik | Katalog hanya memuat pakaian yang benar-benar siap dibeli pembeli |
| DD-13 | Autentikasi email dan password saja pada MVP | Menjaga cakupan MVP tetap ramping dan sepenuhnya gratis pada kuota Spark Plan |
| DD-14 | Seluruh transaksi diarahkan langsung ke WhatsApp | Menghilangkan kompleksitas legal, perizinan perbankan, dan biaya gateway pembayaran |
| DD-22 | Seed kategori baku: Atasan, Bawahan, Dress, Outerwear, Hijab, Aksesori | Kategori pakaian esensial untuk pasar pakaian preloved Indonesia |
| DD-26 | Model data NoSQL Firestore dengan denormalisasi array gambar pada dokumen produk | Memangkas jumlah pembacaan dokumen (*document reads*) hingga 50% untuk efisiensi kuota Spark Plan |
| DD-27 | Pencarian berbasis array token kata kunci (`search_keywords`) pada Firestore | Solusi pencarian gratis dan andal tanpa memerlukan Cloud Functions atau layanan pihak ketiga berbayar |
| DD-28 | Seluruh pengujian aturan keamanan menggunakan Firebase Local Emulator Suite | Memungkinkan pengujian otomatis lengkap secara lokal tanpa memakan kuota produksi dan tanpa biaya |

### L.2 Asumsi (Assumptions)

| ID | Asumsi |
|---|---|
| AS-01 | Target rilis perdana adalah pengujian tertutup (*closed testing*) pada platform Android sebelum rilis produksi publik. |
| AS-02 | Pengembang tunggal dibantu oleh AI coding agent. |
| AS-03 | Penggunaan kuota awal Loopin berada dalam rentang kuota gratis harian Firebase Spark Plan (≤ 50.000 reads/hari dan ≤ 20.000 writes/hari). |
| AS-04 | Target pasar utama adalah Indonesia (mata uang Rupiah, bahasa Indonesia, format nomor telepon default kode 62). |
| AS-05 | Penyimpanan sesi lokal dikelola secara andal oleh Firebase Authentication SDK. |

### L.3 Open Questions (Perlu Konfirmasi Pemilik Project)

| ID | Pertanyaan | Tindak Lanjut yang Direkomendasikan |
|---|---|---|
| OQ-01 | Apakah kebijakan DD-03 (edit harga sekecil apa pun memicu moderasi ulang) perlu dilonggarkan untuk perubahan harga saja? | Rekomendasi: pertahankan moderasi ulang pada MVP demi keamanan transaksi, evaluasi kelonggaran pasca-MVP. |
| OQ-02 | URL domain hosting publik untuk dokumen legal Kebijakan Privasi di Google Play Store? | Rekomendasi: manfaatkan Firebase Hosting gratis (Spark Plan) untuk menyajikan halaman HTML statis Kebijakan Privasi. |
| OQ-03 | Apakah di masa depan project bersedia beralih ke Blaze Plan ($0 Pay-as-you-go) untuk mengaktifkan Cloud Functions otomatis? | Rekomendasi: tetap berada di Spark Plan selama masa pengembangan dan validasi MVP; pertimbangkan Blaze hanya bila metrik pengguna telah bertumbuh. |

---

## M. Urutan Implementasi yang Disarankan

Pengembangan fitur dilakukan secara bertahap mengikuti prinsip fondasi terlebih dahulu (*foundation-first approach*):

| Fase | Cakupan Pekerjaan | Deliverable & Requirement Terkait |
|---|---|---|
| **Fase 0** | Setup project Flutter, inisialisasi Firebase CLI, konfigurasi `firebase.json`, setup Firebase Local Emulator Suite, dan konfigurasi environment | NFR-MNT-001, NFR-SEC-002 |
| **Fase 1** | Konfigurasi Cloud Firestore (`firestore.rules`, `firestore.indexes.json`), Firebase Storage (`storage.rules`), data awal kategori (`seed`), dan unit test rules pada emulator | Bagian F, Bagian G, NFR-SEC-001..006 |
| **Fase 2** | Autentikasi Firebase Auth, pembuatan profil otomatis, session listener, role-based routing (GoRouter), reset password, dan kelola profil | FR-AUTH-001..005, FR-PROFILE-001/002, FR-LEGAL-001 |
| **Fase 3** | Beranda, penjelajahan katalog produk, pencarian kata kunci (`search_keywords`), filter kategori/ukuran/harga, dan detail produk | FR-HOME-001, FR-CATALOG-001..004, FR-PRODUCT-001 |
| **Fase 4** | Tambah produk (kompresi & upload foto ke Storage), edit produk, hapus produk, manajemen status ketersediaan, menu Produk Saya, integrasi tombol WhatsApp, dan formulir pelaporan | FR-PRODUCT-002..006, FR-IMAGE-001, FR-WA-001, FR-MYPROD-001, FR-REPORT-001 |
| **Fase 5** | Antarmuka Admin: Dashboard metrik, antrean moderasi produk (WriteBatch + audit log), manajemen pengguna (suspend/reaktivasi), CRUD kategori, dan penanganan laporan | FR-ADM-001..010 |
| **Fase 6** | Hardening keamanan, integrasi penghapusan akun mandiri, pengujian alur komprehensif, build APK/AAB release Android, dan audit kesiapan Play Store | Bagian J, NFR-PLAY-001 |
