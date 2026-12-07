import '../constants/app_constants.dart';
import 'whatsapp_helper.dart';

/// Validator input form aplikasi Loopin
class Validators {
  const Validators._();

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi.';
    }
    final emailRegex = RegExp(r'^[\w-\.+]+@([\w-]+\.)+[\w-]{2,}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    if (value.length < AppConstants.minPasswordLength) {
      return 'Kata sandi minimal ${AppConstants.minPasswordLength} karakter.';
    }
    return null;
  }

  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    final trimmed = value.trim();
    if (trimmed.length < AppConstants.minNameLength ||
        trimmed.length > AppConstants.maxNameLength) {
      return 'Nama lengkap harus antara ${AppConstants.minNameLength}–${AppConstants.maxNameLength} karakter.';
    }
    return null;
  }

  static String? validateWhatsApp(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor WhatsApp wajib diisi untuk penjual.';
    }
    if (!WhatsAppHelper.isValidNumber(value)) {
      return 'Nomor WhatsApp tidak valid (contoh: 08123456789 atau 628123456789).';
    }
    return null;
  }

  static String? validateCity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Opsional
    }
    if (value.trim().length > AppConstants.maxCityLength) {
      return 'Nama kota maksimal ${AppConstants.maxCityLength} karakter.';
    }
    return null;
  }

  static String? validateProductTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Judul produk wajib diisi.';
    }
    final trimmed = value.trim();
    if (trimmed.length < AppConstants.minTitleLength ||
        trimmed.length > AppConstants.maxTitleLength) {
      return 'Judul produk harus antara ${AppConstants.minTitleLength}–${AppConstants.maxTitleLength} karakter.';
    }
    return null;
  }

  static String? validateProductDesc(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Deskripsi produk wajib diisi.';
    }
    final trimmed = value.trim();
    if (trimmed.length < AppConstants.minDescLength ||
        trimmed.length > AppConstants.maxDescLength) {
      return 'Deskripsi harus antara ${AppConstants.minDescLength}–${AppConstants.maxDescLength} karakter.';
    }
    return null;
  }

  static String? validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Harga produk wajib diisi.';
    }
    final cleanValue = value.replaceAll(RegExp(r'\D'), '');
    final number = int.tryParse(cleanValue);
    if (number == null) {
      return 'Harga harus berupa angka bulat.';
    }
    if (number < AppConstants.minPrice || number > AppConstants.maxPrice) {
      return 'Harga harus antara Rp 1.000 s.d. Rp 100.000.000.';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName wajib diisi.';
    }
    return null;
  }
}
