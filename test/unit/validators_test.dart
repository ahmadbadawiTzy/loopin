import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/utils/validators.dart';

void main() {
  group('Validators Tests', () {
    test('validateEmail validates RFC compliant emails', () {
      expect(Validators.validateEmail('user@loopin.com'), isNull);
      expect(Validators.validateEmail('user.name@sub.domain.co.id'), isNull);
      expect(Validators.validateEmail('seller+shop@loopin.store'), isNull);
      expect(Validators.validateEmail('admin@preloved.studio'), isNull);
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail('user@domain'), isNotNull);
    });

    test('validatePassword enforces minimum 8 characters according to AppConstants', () {
      expect(Validators.validatePassword('12345678'), isNull);
      expect(Validators.validatePassword('securePassword123'), isNull);
      expect(Validators.validatePassword('1234567'), isNotNull);
      expect(Validators.validatePassword(''), isNotNull);
      expect(Validators.validatePassword(null), isNotNull);
    });

    test('validateFullName enforces length boundaries', () {
      expect(Validators.validateFullName('Budi Santoso'), isNull);
      expect(Validators.validateFullName('A'), isNotNull); // Too short
      expect(Validators.validateFullName(''), isNotNull);
    });

    test('validatePrice enforces price range (1.000 s.d. 100.000.000)', () {
      expect(Validators.validatePrice('50000'), isNull);
      expect(Validators.validatePrice('Rp 50.000'), isNull);
      expect(Validators.validatePrice('1000'), isNull);
      expect(Validators.validatePrice('100000000'), isNull);
      expect(Validators.validatePrice('500'), isNotNull); // Below min
      expect(Validators.validatePrice('100000001'), isNotNull); // Above max
      expect(Validators.validatePrice('abc'), isNotNull);
      expect(Validators.validatePrice(''), isNotNull);
    });

    test('validateProductTitle enforces length boundaries', () {
      expect(
        Validators.validateProductTitle('Jaket Denim Levi Vintage'),
        isNull,
      );
      expect(Validators.validateProductTitle('Ab'), isNotNull); // Below 3 chars
      expect(Validators.validateProductTitle(''), isNotNull);
    });

    test('validateWhatsApp validates phone numbers', () {
      expect(Validators.validateWhatsApp('081234567890'), isNull);
      expect(Validators.validateWhatsApp('+6281234567890'), isNull);
      expect(Validators.validateWhatsApp('123'), isNotNull);
      expect(Validators.validateWhatsApp('abcd'), isNotNull);
      expect(Validators.validateWhatsApp(''), isNotNull);
    });
  });
}
