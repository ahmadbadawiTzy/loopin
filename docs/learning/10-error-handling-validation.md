# MODULE 10 — Error Handling & Validation 🛡️⚠️

Hukum Murphy di software engineering berbunyi:
> *"Anything that can go wrong, will go wrong."*  
> (Segala sesuatu yang punya potensi salah, cepat atau lambat pasti akan salah).

Koneksi internet user tiba-tiba mati saat checkout, server database sedang overload, user iseng memasukkan harga `-50000`, atau mengupload file PDF berkedok foto baju.

Aplikasi amatir akan langsung **crash (layar merah/tertutup sendiri)** atau menampilkan pesan error mentah yang membingungkan: `"PostgrestException: 42P01: relation 'orders' does not exist"`.
Aplikasi profesional dirancang dengan prinsip **Defensive Programming**: selalu siap menghadapi kegagalan dan memberikan pesan yang manusiawi kepada pengguna.

Di modul ini, kita bakal membedah bagaimana strategi pertahanan Loopin dibangun.

---

## 1. Learning Objectives

Setelah mempelajari modul ini, lu diharapkan mampu:
1. Memahami prinsip **Defensive Programming** dan **Fail-Safe Design**.
2. Membedakan antara **Input Validation** (di UI) dan **Business Logic Validation** (di Repository/Backend).
3. Menerapkan blok **`try-catch-finally`** dan teknik **Exception Mapping**.
4. Memahami bahaya membocorkan pesan error teknis ke pengguna akhir.
5. Mempelajari sistem logging terpusat via `AppLogger`.

---

## 2. Lapisan Pertahanan Validasi di Loopin

```mermaid
flowchart TD
    subgraph Layer 1: UI Input Validation
        V1[Regex & Boundary Validators]
        V1 -->|Gagal: Munculkan pesan error di bawah textfield| User1[Pengguna]
    end

    subgraph Layer 2: Domain Logic Validation
        V1 -->|Lolos| V2[Business Rules in Notifier / Repo]
        V2 -->|Contoh: Admin dilarang jual baju / Beli barang sendiri| V2Fail[Lempar AppException]
    end

    subgraph Layer 3: Database & Security Constraints
        V2 -->|Lolos| V3[Database RLS & Constraints]
        V3 -->|Contoh: Foreign Key, Check Price > 0| DB[(PostgreSQL)]
    end
```

---

## 3. Code Walkthrough: Implementasi Nyata di Loopin

### A. Form Input Validation (Client-Side)
Buka file [`lib/core/utils/validators.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/core/utils/validators.dart#L40-L65).

```dart
// Dikutip langsung dari lib/core/utils/validators.dart baris 40-65
  static String? validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.valRequired;
    }

    // Bersihkan karakter non-digit (misal: "Rp", ".", ",")
    final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
    final price = int.tryParse(cleaned);

    if (price == null) {
      return AppStrings.valPriceInvalid;
    }

    if (price < AppConstants.minProductPrice) {
      return AppStrings.valPriceMin(
        CurrencyFormatter.formatRupiah(AppConstants.minProductPrice),
      );
    }

    if (price > AppConstants.maxProductPrice) {
      return AppStrings.valPriceMax(
        CurrencyFormatter.formatRupiah(AppConstants.maxProductPrice),
      );
    }

    return null; // Valid!
  }
```

#### Analisis:
1. **Sanitization (`value.replaceAll(...)`)**: Sebelum diuji, karakter pemisah format dibersihkan terlebih dahulu. User yang mengetik `"Rp 50.000"` tetap bisa diproses dengan benar.
2. **Safe Parsing (`int.tryParse`)**: Dilarang memakai `int.parse(value)`! Karena jika user memasukkan huruf, `int.parse` akan melempar unhandled `FormatException` yang membuat aplikasi crash. `int.tryParse` mengembalikan `null` dengan aman jika format tidak valid.
3. **Boundary Enforcing**: Membatasi harga minimal (Rp 1.000) dan maksimal (Rp 100 Juta).

---

### B. Exception Mapping di Repository Layer
Mengapa kita dilarang menampilkan exception bawaan Supabase/Database langsung ke UI?
- **Alasan Keamanan:** Pesan error database bisa membocorkan nama tabel, struktur kolom, dan versi server kepada hacker.
- **Alasan Pengalaman Pengguna (UX):** User biasa tidak paham apa itu `PostgrestException: 23505`. User hanya perlu tahu: *"Email ini sudah terdaftar, silakan gunakan email lain."*

Buka file [`lib/features/profile/data/profile_repository.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/lib/features/profile/data/profile_repository.dart#L70-L85).

```dart
// Dikutip langsung dari lib/features/profile/data/profile_repository.dart baris 70-85
    } catch (e, st) {
      if (e is AppException) rethrow;
      AppLogger.error('Error saving seller contact in Supabase', e, st);
      final msg = e is PostgrestException ? e.message : 'Gagal menyimpan nomor WhatsApp.';
      throw ServerException(msg);
    }
```

#### Analisis:
1. **`AppLogger.error(..., e, st)`**: Detail error teknis dan stack trace lengkap dicatat secara privat di konsol developer (`lib/core/logging/app_logger.dart`) untuk keperluan debugging teknis.
2. **`throw ServerException(...)`**: Yang dilempar ke layer atas hanyalah objek `ServerException` dengan pesan bahasa Indonesia yang bersih dan aman.

---

## 4. Practical Exercise

1. Buka file [`test/unit/validators_test.dart`](file:///home/ahmadbadawi/Documents/CodinganKu/Flutter/loopin/test/unit/validators_test.dart).
2. Lihat bagaimana unit test menguji kasus-kasus ekstrem:
   - Password kurang dari 8 karakter.
   - Format email tanpa `@` atau tanpa domain `.com`.
   - Nomor WhatsApp diawali `08`, `628`, `+628`, atau mengandung spasi/tanda strip.
3. Jalankan `flutter test test/unit/validators_test.dart` di terminal dan amati bagaimana validator menangkap setiap potensi kesalahan.

---

## 5. Chapter Summary

Sistem penanganan error di Loopin menjamin kestabilan aplikasi:
- **Validators** menyaring data busuk di pintu gerbang tampilan (UI).
- **Safe Type Parsing** mencegah unhandled crash di memori.
- **Exception Mapping** menerjemahkan error mesin menjadi pesan yang manusiawi dan aman.
- **Centralized Logger** memudahkan developer melacak akar masalah tanpa mengorbankan privasi pengguna.

Setelah aplikasi kebal dari input buruk dan error jaringan, mari kita pelajari bagaimana membuktikan kualitasnya lewat pengujian otomatis di **[MODULE 11 — Testing & Quality Assurance](./11-testing-quality.md)**! 🚀
