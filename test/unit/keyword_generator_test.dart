import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/utils/keyword_generator.dart';

void main() {
  group('KeywordGenerator Tests', () {
    test('generates lowercase tokens for catalog search', () {
      final tokens = KeywordGenerator.generateKeywords(
        'Baju Kaos Vintage Uniqlo',
      );

      expect(tokens, contains('baju'));
      expect(tokens, contains('kaos'));
      expect(tokens, contains('vintage'));
      expect(tokens, contains('uniqlo'));
    });

    test('ignores special characters, symbols, and extra whitespace', () {
      final tokens = KeywordGenerator.generateKeywords(
        'Jaket Denim (Size M) - Original!!!',
      );

      expect(tokens, contains('jaket'));
      expect(tokens, contains('denim'));
      expect(tokens, contains('size'));
      expect(tokens, contains('original'));
      expect(tokens.any((String t) => t.contains('!')), isFalse);
      expect(tokens.any((String t) => t.contains('(')), isFalse);
    });

    test('handles empty or whitespace-only strings gracefully', () {
      expect(KeywordGenerator.generateKeywords(''), isEmpty);
      expect(KeywordGenerator.generateKeywords('   '), isEmpty);
    });
  });
}
