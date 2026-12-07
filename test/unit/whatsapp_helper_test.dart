import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/utils/whatsapp_helper.dart';

void main() {
  group('WhatsAppHelper Tests', () {
    test('normalizes various Indonesian phone formats to E.164 (62...)', () {
      expect(WhatsAppHelper.normalizeNumber('081234567890'), '6281234567890');
      expect(WhatsAppHelper.normalizeNumber('+6281234567890'), '6281234567890');
      expect(WhatsAppHelper.normalizeNumber('6281234567890'), '6281234567890');
      expect(WhatsAppHelper.normalizeNumber('0812-3456-7890'), '6281234567890');
      expect(WhatsAppHelper.normalizeNumber('0812 3456 7890'), '6281234567890');
    });

    test('validates phone numbers correctly', () {
      expect(WhatsAppHelper.isValidNumber('081234567890'), isTrue);
      expect(WhatsAppHelper.isValidNumber('+6281234567890'), isTrue);
      expect(WhatsAppHelper.isValidNumber('123'), isFalse); // Too short
      expect(WhatsAppHelper.isValidNumber(''), isFalse);
      expect(WhatsAppHelper.isValidNumber(null), isFalse);
    });

    test('builds sanitized inquiry message with template', () {
      final msg = WhatsAppHelper.buildMessage(
        productTitle: 'Jaket Denim Vintage',
        price: 150000,
      );

      expect(msg, contains('Jaket Denim Vintage'));
      expect(msg, contains('Rp 150.000'));
      expect(msg, contains('Loopin'));
      expect(msg, contains('tersedia'));
    });

    test('builds valid wa.me URI with URL-encoded message', () {
      final uri = WhatsAppHelper.buildUri(
        normalizedPhone: '6281234567890',
        message: 'Halo, apakah produk ini masih tersedia?',
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(
        uri.queryParameters['text'],
        'Halo, apakah produk ini masih tersedia?',
      );
    });
  });
}
