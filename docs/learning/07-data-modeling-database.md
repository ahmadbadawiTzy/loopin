# MODULE 07 — Data Modeling & Database Engineering 🗄️💾

Aplikasi hebat tidak ada artinya tanpa fondasi data yang solid. Di marketplace seperti **Loopin**, kesalahan dalam pemodelan data bisa berakibat fatal:
- Saldo atau harga salah kalkulasi karena tipe data tidak presisi.
- Foto produk hilang karena relasi ID tabel terputus (*orphaned records*).
- Hacker bisa melihat nomor WhatsApp pribadi penjual karena izin akses database (*Row Level Security*) bocor.

Di modul ini, kita bakal membedah bagaimana pemodelan data dilakukan di sisi client (Dart) dan bagaimana data tersebut dipetakan ke database relasional modern **PostgreSQL via Supabase**.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Membedakan antara **Entity**, **Domain Model**, dan **Data Transfer Object (DTO)**.
2. Memahami proses **Serialization** (`toMap`) dan **Deserialization** (`fromMap`).
3. Menganalisis skema relasional tabel database Loopin (One-to-Many, Foreign Keys).
4. Memahami konsep keamanan data database melalui **Row Level Security (RLS)**.
5. Menjelaskan mekanisme penyimpanan file biner (gambar pakaian) di **Object Storage**.

---

## 2. Skema Relasional Database Loopin (PostgreSQL / Supabase)

Berikut adalah diagram relasi entitas (*Entity-Relationship Diagram*) aktual dari database Loopin:

```mermaid
erDiagram
    PROFILES ||--o{ PRODUCTS : "menjual"
    PROFILES ||--o{ ORDERS : "membeli"
    PROFILES ||--o| SELLER_CONTACTS : "memiliki nomor WA privat"
    CATEGORIES ||--o{ PRODUCTS : "mengelompokkan"
    PRODUCTS ||--o{ PRODUCT_IMAGES : "memiliki foto"
    PRODUCTS ||--o{ ORDERS : "dipesan dalam"
    PROFILES ||--o{ ADMIN_LOGS : "mencatat audit"

    PROFILES {
        uuid id PK
        string full_name
        string email
        string city
        string avatar_url
        string role
        string account_status
        timestamp created_at
    }

    SELLER_CONTACTS {
        uuid id PK,FK
        string whatsapp_number
        timestamp updated_at
    }

    CATEGORIES {
        string id PK
        string name
        string slug
        int sort_order
        bool is_active
    }

    PRODUCTS {
        string id PK
        uuid seller_id FK
        string category_id FK
        string title
        text description
        bigint price
        string size
        string condition
        string status
        string moderation_status
        timestamp created_at
    }

    PRODUCT_IMAGES {
        bigint id PK
        string product_id FK
        string storage_path
        string download_url
        int sort_order
    }

    ORDERS {
        string id PK
        string order_number UK
        string product_id FK
        uuid buyer_id FK
        uuid seller_id FK
        string status
        bigint agreed_price
        timestamp created_at
    }
```

---

## 3. Serialization vs Deserialization di Dart

Komputer berkomunikasi lewat jaringan dalam format teks terstruktur (seperti JSON atau Map). Sedangkan kode aplikasi Flutter bekerja dengan Objek bertipe data kuat (*Type-Safe Object*).

```
Database / Supabase (JSON / Map) 
         │
         ▼  fromMap() (Deserialization: teks JSON diubah jadi Objek Dart)
  Objek Product (Type-Safe: product.price, product.title)
         │
         ▼  toMap() (Serialization: Objek Dart diubah kembali jadi JSON Map)
Database / Supabase (INSERT / UPDATE SQL)
```

### Code Evidence di Loopin:
Buka file [`lib/features/catalog/models/product.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/catalog/models/product.dart#L143-L165).

```dart
// Dikutip langsung dari lib/features/catalog/models/product.dart baris 143-165
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'seller_id': sellerId,
      'seller_name': sellerName,
      'seller_city': sellerCity,
      'category_id': categoryId,
      'category_name': categoryName,
      'title': title,
      'description': description,
      'price': price,
      'size': size,
      'size_notes': sizeNote,
      'condition': condition,
      'condition_notes': conditionNote,
      'status': status,
      'moderation_status': moderationStatus,
      'moderation_reason': moderationReason,
      'moderated_by': moderatedBy,
      'moderated_at': moderatedAt?.toIso8601String(),
      'sold_at': soldAt?.toIso8601String(),
      'search_keywords': searchKeywords,
      'images': images.map((e) => e.toMap()).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
```

#### Analisis:
1. Perhatikan bahwa field waktu `DateTime` dikonversi ke format standar ISO 8601 string (`.toIso8601String()`) agar PostgreSQL dapat memparsingnya menjadi tipe data `timestamptz` secara akurat tanpa masalah zona waktu.
2. Relasi gambar `List<ProductImage>` diserialisasi secara rekursif menggunakan `.map((e) => e.toMap()).toList()`.

---

## 4. Keamanan Database: Row Level Security (RLS)

Di database jadul (MySQL tradisional), biasanya semua query diizinkan dan keamanan hanya diatur di level aplikasi backend. Jika aplikasi punya bug, seluruh data bisa dibobol.

Di **PostgreSQL / Supabase**, kita menerapkan **Row Level Security (RLS)**: aturan keamanan diletakkan **langsung di dalam mesin database**.

### Contoh Kebijakan RLS Nyata di Loopin:
1. **Tabel `seller_contacts` (Nomor WhatsApp Penjual):**
   - Mengapa tabel ini dipisah dari tabel `profiles`?  
     **Privasi!** Nomor WA adalah data sensitif. Siapa saja boleh melihat nama dan kota penjual di profil publik, tapi nomor WA hanya boleh dibaca jika ada pesanan resmi atau oleh pemilik nomor itu sendiri.
   - Aturan RLS menegakkan: `auth.uid() = id` (Hanya pemilik akun yang bisa mengedit nomor WA-nya).
2. **Tabel `orders` (Transaksi Pesanan):**
   - Aturan RLS memastikan pembeli hanya bisa melihat pesanan miliknya (`buyer_id = auth.uid()`), dan penjual hanya bisa melihat pesanan yang masuk ke tokonya (`seller_id = auth.uid()`). Orang luar dilarang mengintip transaksi orang lain!

---

## 5. Object Storage untuk Gambar Baju

Database relasional SQL **bukan tempat yang baik untuk menyimpan file gambar atau video** (bisa membuat ukuran database bengkak bergiga-giga dan query jadi lambat luar biasa).

Di Loopin:
1. File fisik foto baju di-compress di HP user via `flutter_image_compress` hingga di bawah 2 MB.
2. File biner di-upload ke **Supabase Storage Bucket** (`product_images`).
3. Yang disimpan di tabel database `product_images` hanyalah **URL publik teks** (`download_url`) dan **path folder** (`storage_path`).

---

## 6. Practical Exercise

1. Buka file [`lib/features/order/data/order_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/order/data/order_repository.dart#L40-L75).
2. Temukan method `createOrder(...)`.
3. Analisis kolom apa saja yang di-insert ke tabel `orders`.
4. Bagaimana nomor unik pesanan (misal: `LP-20261030-A1B2`) digenerate sebelum disimpan?

---

## 7. Chapter Summary

Data Modeling adalah tulang punggung sebuah sistem perangkat lunak:
- **Model Dart** menjamin data yang beredar di layar Flutter selalu konsisten dan *type-safe*.
- **PostgreSQL Relasional** menjaga integritas relasi antar data melalui foreign key constraints.
- **Row Level Security (RLS)** melindungi hak akses data langsung di level basis data.
- **Object Storage** memisahkan penyimpanan file biner besar dari tabel database relasional.

Setelah memahami bagaimana data disimpan, mari kita pelajari bagaimana data diambil melalui operasi non-blocking di **[MODULE 08 — Asynchronous Programming](./08-asynchronous-programming.md)**! 🚀
