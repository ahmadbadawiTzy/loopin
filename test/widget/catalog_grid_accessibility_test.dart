import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/catalog/presentation/widgets/product_card.dart';

void main() {
  for (final width in [320.0, 360.0, 390.0, 920.0]) {
    for (final scale in [1.0, 2.5]) {
      testWidgets('catalog card fits long metadata at ${width.toInt()} dp', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final product = Product(
          id: 'accessibility-card',
          sellerId: 'seller',
          sellerName: 'Penjual',
          sellerCity: 'Jakarta Selatan',
          categoryId: 'outerwear',
          categoryName: 'Jaket preloved',
          title: 'Jaket panjang edisi musim dingin dengan lapisan tambahan',
          description: '',
          searchKeywords: const [],
          price: 100000000,
          size: 'XXXL',
          condition: 'like_new',
          status: 'sold',
          images: const [],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: Builder(
                  builder: (context) {
                    return GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      gridDelegate: ProductCard.gridDelegate(context),
                      itemCount: 1,
                      itemBuilder: (_, _) => ProductCard(product: product),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        final card = tester.getRect(find.byType(ProductCard));
        expect(
          card.width,
          scale == 1 ? lessThan(width * .55) : greaterThanOrEqualTo(290),
        );
        expect(find.text('Rp 100.000.000'), findsOneWidget);
        expect(
          card.contains(tester.getRect(find.text('Rp 100.000.000')).center),
          isTrue,
        );
        expect(find.text('Terjual'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
