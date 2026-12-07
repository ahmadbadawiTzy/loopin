import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter Tests', () {
    test('formats positive rupiah amounts correctly', () {
      expect(CurrencyFormatter.format(50000), 'Rp 50.000');
      expect(CurrencyFormatter.format(1500000), 'Rp 1.500.000');
      expect(CurrencyFormatter.format(1000), 'Rp 1.000');
      expect(CurrencyFormatter.format(0), 'Rp 0');
    });

    test('parses formatted rupiah string to number', () {
      expect(CurrencyFormatter.parse('Rp 50.000'), 50000);
      expect(CurrencyFormatter.parse('50.000'), 50000);
      expect(CurrencyFormatter.parse('Rp 1.500.000'), 1500000);
      expect(CurrencyFormatter.parse(''), 0);
      expect(CurrencyFormatter.parse('abc'), 0);
    });

    test('formats compact thousands and millions', () {
      expect(CurrencyFormatter.formatCompact(50000), 'Rp 50rb');
      expect(CurrencyFormatter.formatCompact(1500000), 'Rp 1.5jt');
      expect(CurrencyFormatter.formatCompact(500), 'Rp 500');
    });
  });
}
