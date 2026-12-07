import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/constants/app_constants.dart';
import 'package:loopin/core/utils/whatsapp_helper.dart';
import 'package:loopin/features/auth/models/user_profile.dart';
import 'package:loopin/features/catalog/models/product.dart';

void main() {
  group('Product Moderation Rules & Status Tests', () {
    test('New product defaults to pending moderation status', () {
      final now = DateTime.now();
      final product = Product(
        id: 'prod-123',
        sellerId: 'user-456',
        sellerName: 'Budi Santoso',
        sellerCity: 'Jakarta',
        categoryId: 'cat-tops',
        categoryName: 'Atasan',
        title: 'Baju Kemeja Vintage',
        searchKeywords: const ['baju', 'kemeja', 'vintage'],
        description: 'Baju kemeja vintage bahan adem terawat',
        price: 75000,
        size: 'L',
        condition: 'good',
        status: AppConstants.statusAvailable,
        moderationStatus: AppConstants.modPending,
        images: const [],
        createdAt: now,
        updatedAt: now,
      );

      expect(product.moderationStatus, equals(AppConstants.modPending));
      expect(product.isPending, isTrue);
      expect(product.isApproved, isFalse);
      expect(product.isRejected, isFalse);
    });

    test('Rejected product correctly reflects rejection status and reason', () {
      final now = DateTime.now();
      final product = Product(
        id: 'prod-999',
        sellerId: 'user-456',
        sellerName: 'Budi Santoso',
        categoryId: 'cat-tops',
        categoryName: 'Atasan',
        title: 'Baju Polos',
        searchKeywords: const ['baju', 'polos'],
        description: 'Baju polos',
        price: 50000,
        size: 'M',
        condition: 'fair',
        status: AppConstants.statusAvailable,
        moderationStatus: AppConstants.modRejected,
        moderationReason:
            'Foto pakaian buram dan tidak memenuhi standar katalog.',
        images: const [],
        createdAt: now,
        updatedAt: now,
      );

      expect(product.isRejected, isTrue);
      expect(product.isPending, isFalse);
      expect(product.isApproved, isFalse);
      expect(product.moderationReason, isNotNull);
      expect(product.moderationReason, contains('buram'));
    });
  });

  group('Profile & Seller Contact Handling Tests', () {
    test('UserProfile copyWith updates values accurately', () {
      final now = DateTime.now();
      final original = UserProfile(
        uid: 'user-001',
        fullName: 'Ahmad User',
        email: 'ahmad@example.com',
        role: AppConstants.roleUser,
        accountStatus: AppConstants.accountActive,
        createdAt: now,
        updatedAt: now,
      );

      final updated = original.copyWith(
        fullName: 'Ahmad Badawi',
        city: 'Bandung',
      );

      expect(updated.fullName, equals('Ahmad Badawi'));
      expect(updated.city, equals('Bandung'));
      expect(updated.role, equals(AppConstants.roleUser));
      expect(updated.isActive, isTrue);
    });

    test(
      'WhatsApp normalization handles empty string and invalid formats safely',
      () {
        expect(WhatsAppHelper.normalizeNumber(''), isNull);
        expect(WhatsAppHelper.normalizeNumber('   '), isNull);
        expect(WhatsAppHelper.normalizeNumber('abc'), isNull);
        expect(
          WhatsAppHelper.normalizeNumber('08123456789'),
          equals('628123456789'),
        );
        expect(
          WhatsAppHelper.normalizeNumber('+628123456789'),
          equals('628123456789'),
        );
      },
    );
  });
}
