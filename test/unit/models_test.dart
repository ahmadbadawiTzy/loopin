import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/auth/models/user_profile.dart';
import 'package:loopin/features/catalog/models/category.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/profile/models/seller_contact.dart';
import 'package:loopin/features/report/models/report.dart';

void main() {
  group('Domain Models Serialization Tests', () {
    test('Product model serialize and deserialize matches schema', () {
      final now = DateTime.now();
      final product = Product(
        id: 'prod-123',
        sellerId: 'user-456',
        sellerName: 'Budi Santoso',
        categoryId: 'cat-789',
        categoryName: 'Jaket',
        title: 'Jaket Denim Levi Vintage',
        description: 'Kondisi mulus, jarang dipakai.',
        price: 150000,
        size: 'L',
        condition: 'like_new',
        status: 'available',
        moderationStatus: 'approved',
        images: const [
          ProductImage(
            storagePath: 'product_images/user-456/prod-123/img-1.jpg',
            downloadUrl: 'https://storage.googleapis.com/test.jpg',
            sortOrder: 0,
          ),
        ],
        searchKeywords: const ['jaket', 'denim', 'levi'],
        createdAt: now,
        updatedAt: now,
      );

      final map = product.toMap();
      expect(map['title'], 'Jaket Denim Levi Vintage');
      expect(map['price'], 150000);
      expect(map['seller_id'], 'user-456');
      expect(map['images'], isA<List<dynamic>>());

      final fromMap = Product.fromMap('prod-123', map);
      expect(fromMap.id, 'prod-123');
      expect(fromMap.title, 'Jaket Denim Levi Vintage');
      expect(fromMap.price, 150000);
      expect(fromMap.images.length, 1);
      expect(
        fromMap.images.first.storagePath,
        'product_images/user-456/prod-123/img-1.jpg',
      );
    });

    test('UserProfile model serialization and status getters', () {
      final now = DateTime.now();
      final user = UserProfile(
        uid: 'user-001',
        fullName: 'Ahmad Badawi',
        email: 'ahmad@loopin.com',
        city: 'Jakarta',
        role: 'user',
        accountStatus: 'active',
        createdAt: now,
        updatedAt: now,
      );

      expect(user.isAdmin, isFalse);
      expect(user.isActive, isTrue);
      expect(user.id, 'user-001');

      final map = user.toMap();
      expect(map['email'], 'ahmad@loopin.com');
      expect(map['full_name'], 'Ahmad Badawi');

      final adminUser = UserProfile(
        uid: 'admin-001',
        fullName: 'Super Admin',
        email: 'admin@loopin.com',
        role: 'admin',
        createdAt: now,
        updatedAt: now,
      );
      expect(adminUser.isAdmin, isTrue);
    });

    test('SellerContact model keeps WhatsApp number protected', () {
      final contact = SellerContact(
        uid: 'user-123',
        whatsappNumber: '081234567890',
        updatedAt: DateTime.now(),
      );

      final map = contact.toMap();
      expect(map['whatsapp_number'], '081234567890');

      final fromMap = SellerContact.fromMap('user-123', map);
      expect(fromMap.whatsappNumber, '081234567890');
      expect(fromMap.uid, 'user-123');
    });

    test('Category model properties and map conversion', () {
      final now = DateTime.now();
      final category = Category(
        id: 'cat-01',
        name: 'Kaos & Polo',
        slug: 'kaos-polo',
        sortOrder: 1,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );

      final map = category.toMap();
      expect(map['name'], 'Kaos & Polo');
      expect(map['slug'], 'kaos-polo');
      expect(map['is_active'], isTrue);

      final fromMap = Category.fromMap('cat-01', map);
      expect(fromMap.id, 'cat-01');
      expect(fromMap.slug, 'kaos-polo');
    });

    test('Report model tracks violation targets and resolution notes', () {
      final now = DateTime.now();
      final report = Report(
        id: 'rep-01',
        reporterId: 'user-100',
        targetType: 'product',
        productId: 'prod-500',
        targetLabel: 'Jaket Imitasi',
        reason: 'fraud',
        description: 'Barang palsu tidak sesuai deskripsi',
        status: 'pending',
        createdAt: now,
        updatedAt: now,
      );

      final map = report.toMap();
      expect(map['target_type'], 'product');
      expect(map['reason'], 'fraud');
      expect(map['status'], 'pending');

      final fromMap = Report.fromMap('rep-01', map);
      expect(fromMap.id, 'rep-01');
      expect(fromMap.reason, 'fraud');
      expect(fromMap.targetLabel, 'Jaket Imitasi');
    });

    test('Product.copyWith preserves and updates brand and stockQuantity', () {
      final now = DateTime.now();
      final product = Product(
        id: 'prod-1',
        sellerId: 'seller-1',
        sellerName: 'Penjual',
        categoryId: 'atasan',
        categoryName: 'Atasan',
        title: 'Kemeja Linen',
        brand: 'Uniqlo',
        stockQuantity: 1,
        searchKeywords: const ['kemeja', 'linen'],
        description: 'Kemeja linen kondisi bagus sekali',
        price: 75000,
        size: 'm',
        condition: 'good',
        images: const [],
        createdAt: now,
        updatedAt: now,
      );

      final updated = product.copyWith(brand: 'Zara', stockQuantity: 0);
      expect(updated.brand, 'Zara');
      expect(updated.stockQuantity, 0);
    });
  });
}
