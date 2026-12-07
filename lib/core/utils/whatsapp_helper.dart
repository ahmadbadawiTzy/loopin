import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';
import '../errors/app_exception.dart';
import 'currency_formatter.dart';

/// Utilitas integrasi WhatsApp yang aman dan kebal URL injection (PRD Bagian H)
class WhatsAppHelper {
  const WhatsAppHelper._();

  static final RegExp _phoneRegex = RegExp(r'^[1-9][0-9]{7,14}$');

  /// Normalisasi input nomor WhatsApp menjadi format digit internasional E.164
  static String? normalizeNumber(String? input) {
    if (input == null || input.trim().isEmpty) return null;

    // Hapus seluruh karakter non-digit
    String digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;

    // Jika diawali '0', ganti menjadi kode negara '62' (Indonesia)
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    }

    // Validasi panjang 8-15 digit
    if (_phoneRegex.hasMatch(digits)) {
      return digits;
    }

    return null;
  }

  /// Memvalidasi apakah string merupakan nomor WhatsApp internasional yang valid
  static bool isValidNumber(String? input) {
    final normalized = normalizeNumber(input);
    return normalized != null;
  }

  /// Menghasilkan pesan otomatis yang bersih dari karakter berbahaya
  static String buildMessage({
    required String productTitle,
    required num price,
  }) {
    // Potong judul maksimal 80 karakter dan hilangkan karakter baris baru / kontrol
    final sanitizedTitle = productTitle
        .replaceAll(RegExp(r'[\r\n\t]'), ' ')
        .trim();
    final truncatedTitle = sanitizedTitle.length > 80
        ? '${sanitizedTitle.substring(0, 77)}...'
        : sanitizedTitle;

    final formattedPrice = CurrencyFormatter.format(price);

    return 'Halo, saya tertarik dengan "$truncatedTitle" seharga $formattedPrice di Loopin. Apakah barang ini masih tersedia?';
  }

  /// Membangun Uri wa.me resmi menggunakan class Uri (kebal URL injection)
  static Uri buildUri({
    required String normalizedPhone,
    required String message,
  }) {
    return Uri.https('wa.me', '/$normalizedPhone', {'text': message});
  }

  /// Membuka aplikasi WhatsApp langsung dengan intent eksternal
  static Future<bool> launchWhatsApp({
    required String rawPhone,
    required String productTitle,
    required num price,
  }) async {
    final phone = normalizeNumber(rawPhone);
    if (phone == null) {
      throw const ValidationException('Nomor WhatsApp penjual tidak valid.');
    }

    final message = buildMessage(productTitle: productTitle, price: price);
    final uri = buildUri(normalizedPhone: phone, message: message);

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        // Fallback coba buka di browser platform
        return await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      return launched;
    } catch (_) {
      return false;
    }
  }

  /// Membuka WhatsApp secara langsung ke nomor tujuan dengan pesan kustom
  static Future<bool> launchDirect({
    required String rawPhone,
    required String message,
  }) async {
    final phone = normalizeNumber(rawPhone);
    if (phone == null) {
      throw const ValidationException('Nomor WhatsApp tidak valid.');
    }

    final uri = buildUri(normalizedPhone: phone, message: message);

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      return launched;
    } catch (_) {
      return false;
    }
  }

  /// Membuka layanan bantuan resmi Admin Loopin via WhatsApp
  static Future<bool> launchAdminSupport({
    String? orderNumber,
    String? contextDescription,
  }) async {
    final String message;
    if (orderNumber != null && orderNumber.isNotEmpty) {
      message =
          'Halo Admin Loopin, saya ingin bertanya mengenai pesanan #$orderNumber.';
    } else if (contextDescription != null && contextDescription.isNotEmpty) {
      message =
          'Halo Admin Loopin, saya membutuhkan bantuan mengenai: $contextDescription';
    } else {
      message = 'Halo Admin Loopin, saya membutuhkan bantuan terkait aplikasi.';
    }

    return launchDirect(
      rawPhone: AppConstants.adminSupportWhatsapp,
      message: message,
    );
  }
}
