# Loopin UML Architecture & Visual Documentation Portal 🗺️🏛️

Selamat datang di portal dokumentasi arsitektur visual resmi **Loopin**!

Seluruh diagram di dalam direktori ini dihasilkan melalui proses **Reverse Engineering** mendalam terhadap codebase aktual aplikasi mobile Loopin (Flutter & Supabase). Diagram disajikan dalam standar formal **UML 2.5 (PlantUML)** dan **Mermaid Architecture Diagrams**, lengkap dengan source code diagram (`.puml`, `.mmd`) serta berkas grafis hasil render siap pakai (`.png`, `.svg`).

---

## 📂 Struktur Direktori Dokumentasi UML

- **[`README.md`](./README.md)**: Portal navigasi utama dan penjelasan detail setiap diagram.
- **[`TOOLING-AND-SKILLS.md`](./TOOLING-AND-SKILLS.md)**: Dokumentasi evaluasi skill discovery, stack teknologi, dan visual design system.
- **[`SOURCE-TRACEABILITY.md`](./SOURCE-TRACEABILITY.md)**: Matriks ketertelusuran hubungan antara elemen UML dengan baris kode asli di `lib/`.
- **`source/`**: Berkas kode sumber diagram (`.puml` dan `.mmd`).
- **`rendered/`**: Berkas gambar grafik beresolusi tinggi (`.png` dan `.svg`) yang siap dibuka langsung.

---

## 🎨 Galeri & Katalog Diagram UML

### 1. Use Case Diagram
- **File Source:** [`source/01-use-case-diagram.puml`](./source/01-use-case-diagram.puml)
- **Render Output:** [`rendered/01-use-case-diagram.png`](./rendered/01-use-case-diagram.png) | [`rendered/01-use-case-diagram.svg`](./rendered/01-use-case-diagram.svg)
- **Tujuan:** Menggambarkan seluruh peran pengguna (*Guest*, *Pengguna Terdaftar/Buyer/Seller*, dan *Administrator*) serta 21 fungsionalitas utama marketplace Loopin.
- **Elemen Kunci:** Generalization role, relationship `<<include>>` (upload foto saat jual pakaian), dan `<<extend>>` (bantuan WhatsApp admin saat buat pesanan).

---

### 2. Activity Diagram
- **Alur Autentikasi:** [`source/02-activity-authentication.puml`](./source/02-activity-authentication.puml) $\rightarrow$ [`rendered/02-activity-authentication.png`](./rendered/02-activity-authentication.png)
  - Memetakan alur login Email/Password vs Google OAuth, validasi `account_status`, dan redirect otomatis role admin/user.
- **Alur Transaksi Pesanan:** [`source/02-activity-core-features.puml`](./source/02-activity-core-features.puml) $\rightarrow$ [`rendered/02-activity-core-features.png`](./rendered/02-activity-core-features.png)
  - Memetakan pencegahan pembelian barang sendiri, BottomSheet, pembentukan nomor `LP-YYYYMMDD-XXXX`, hingga opsi kontak WhatsApp Admin.

---

### 3. Class Diagram
- **Domain Models & Entities:** [`source/03-class-domain-model.puml`](./source/03-class-domain-model.puml) $\rightarrow$ [`rendered/03-class-domain-model.png`](./rendered/03-class-domain-model.png)
  - Struktur lengkap model `Product`, `ProductImage`, `UserProfile`, `SellerContact`, `Category`, `Order`, `Report`, dan `AdminLog`.
- **Data Layer & Repositories:** [`source/03-class-data-layer.puml`](./source/03-class-data-layer.puml) $\rightarrow$ [`rendered/03-class-data-layer.png`](./rendered/03-class-data-layer.png)
  - Kontrak interface abstract `AuthRepository`, `ProductRepository`, `OrderRepository`, dll., beserta implementasi konkrit `Supabase...Repository`.

---

### 4. Sequence Diagram
- **Google Sign-In:** [`source/04-sequence-authentication.puml`](./source/04-sequence-authentication.puml) $\rightarrow$ [`rendered/04-sequence-authentication.png`](./rendered/04-sequence-authentication.png)
  - Kronologi pertukaran token antara UI $\rightarrow$ Notifier $\rightarrow$ GoogleSignIn $\rightarrow$ Supabase Auth Cloud $\rightarrow$ Database profiles.
- **Pembuatan Pesanan:** [`source/04-sequence-main-feature.puml`](./source/04-sequence-main-feature.puml) $\rightarrow$ [`rendered/04-sequence-main-feature.png`](./rendered/04-sequence-main-feature.png)
  - Interaksi waktu nyata saat pembeli menekan konfirmasi pesanan hingga state otomatis refresh via `ref.invalidateSelf()`.

---

### 5. State Machine Diagram
- **File Source:** [`source/05-state-machine.puml`](./source/05-state-machine.puml)
- **Render Output:** [`rendered/05-state-machine.png`](./rendered/05-state-machine.png) | [`rendered/05-state-machine.svg`](./rendered/05-state-machine.svg)
- **Tujuan:** Menunjukkan transisi status siklus hidup pesanan (`pending` $\rightarrow$ `confirmed`/`rejected`/`cancelled` $\rightarrow$ `completed`) dan siklus hidup moderasi produk (`pending` $\rightarrow$ `approved`/`rejected` $\rightarrow$ `sold`/`archived`).

---

### 6. Component Diagram
- **File Source:** [`source/06-component-diagram.puml`](./source/06-component-diagram.puml)
- **Render Output:** [`rendered/06-component-diagram.png`](./rendered/06-component-diagram.png) | [`rendered/06-component-diagram.svg`](./rendered/06-component-diagram.svg)
- **Tujuan:** Memvisualisasikan arsitektur komponen Flutter (Presentation, State Management Riverpod, Data Layer, Core) yang terhubung ke cloud Supabase (PostgREST, GoTrue Auth, S3 Storage, RLS Engine).

---

### 7. Package Diagram
- **File Source:** [`source/07-package-diagram.puml`](./source/07-package-diagram.puml)
- **Render Output:** [`rendered/07-package-diagram.png`](./rendered/07-package-diagram.png) | [`rendered/07-package-diagram.svg`](./rendered/07-package-diagram.svg)
- **Tujuan:** Memperlihatkan batas-batas folder modular di `lib/core` dan `lib/features` serta arah dependensi yang sah.

---

### 8. Deployment Diagram
- **File Source:** [`source/08-deployment-diagram.puml`](./source/08-deployment-diagram.puml)
- **Render Output:** [`rendered/08-deployment-diagram.png`](./rendered/08-deployment-diagram.png) | [`rendered/08-deployment-diagram.svg`](./rendered/08-deployment-diagram.svg)
- **Tujuan:** Topologi fisik perangkat Android (Client Runtime & Google Play Services) yang terhubung via protokol HTTPS TLS 1.3 ke Cluster Cloud Supabase (Edge Network, PostgreSQL Cluster, S3 Object Storage).

---

### 9. Object Diagram
- **File Source:** [`source/09-object-diagram.puml`](./source/09-object-diagram.puml)
- **Render Output:** [`rendered/09-object-diagram.png`](./rendered/09-object-diagram.png) | [`rendered/09-object-diagram.svg`](./rendered/09-object-diagram.svg)
- **Tujuan:** Menampilkan contoh instansiasi konkret objek memori nyata saat transaksi pakaian preloved Levi's berlangsung.

---

### 10. System Architecture Overview (Mermaid)
- **File Source:** [`source/10-system-architecture.mmd`](./source/10-system-architecture.mmd)
- **Render Output:** [`rendered/10-system-architecture.png`](./rendered/10-system-architecture.png) | [`rendered/10-system-architecture.svg`](./rendered/10-system-architecture.svg)
- **Tujuan:** Gambaran arsitektur sistem tingkat tinggi (C4 Model Container level) yang menampilkan alur bolak-balik antara UI, Provider, Repository, PostgREST, RLS, dan Database.

---

### 11. Entity-Relationship Diagram (ERD)
- **File Source:** [`source/12-entity-relationship-diagram.mmd`](./source/12-entity-relationship-diagram.mmd)
- **Render Output:** [`rendered/12-entity-relationship-diagram.png`](./rendered/12-entity-relationship-diagram.png) | [`rendered/12-entity-relationship-diagram.svg`](./rendered/12-entity-relationship-diagram.svg)
- **Tujuan:** Skema basis data relasional PostgreSQL lengkap dengan atribut, primary key, foreign key, dan kardinalitas antar-tabel (`profiles`, `seller_contacts`, `categories`, `products`, `product_images`, `orders`, `reports`, `admin_logs`).

---

## 🔍 Jaminan Kualitas & Verifikasi

Semua diagram telah divalidasi silang terhadap kode sumber nyata di `lib/` dan `test/`:
- **Syntax Valid:** Berhasil dikompilasi 100% oleh parser PlantUML v1.2024.7 (Smetana Layout) dan Mermaid CLI v12.0.0.
- **Format Lengkap:** Tersedia dalam format kode sumber (`.puml`, `.mmd`), grafik vektor tajam (`.svg`), dan grafis raster (`.png`).
- **Read-Only Codebase:** Tidak ada source code aplikasi atau konfigurasi Flutter yang diubah.
