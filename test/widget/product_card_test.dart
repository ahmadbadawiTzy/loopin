import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/catalog/presentation/widgets/product_card.dart';

void main() {
  group('ProductCard Widget Tests', () {
    final testProduct = Product(
      id: 'prod-001',
      sellerId: 'seller-001',
      sellerName: 'Toko Budi',
      categoryId: 'cat-01',
      categoryName: 'Kaos',
      title: 'Baju Kaos Vintage Uniqlo',
      description: 'Deskripsi baju kaos',
      price: 75000,
      size: 'XL',
      condition: 'like_new',
      status: 'available',
      moderationStatus: 'approved',
      images: const [],
      searchKeywords: const ['baju', 'kaos', 'vintage'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    testWidgets('renders product title, formatted price, and size badge', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                height: 320,
                child: ProductCard(product: testProduct, onTap: () {}),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Baju Kaos Vintage Uniqlo'), findsOneWidget);
      expect(find.text('Rp 75.000'), findsOneWidget);
      expect(find.text('XL'), findsOneWidget);
    });

    testWidgets('fires onTap when product card is clicked', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                height: 320,
                child: ProductCard(
                  product: testProduct,
                  onTap: () {
                    tapped = true;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ProductCard));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });
}
