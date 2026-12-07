import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/catalog/presentation/widgets/product_card.dart';
import 'package:loopin/features/wishlist/wishlist_provider.dart';
import 'package:loopin/features/wishlist/wishlist_store.dart';
import 'package:loopin/features/wishlist/wishlist_widgets.dart';

class TestWishlistRepository implements WishlistRepository {
  TestWishlistRepository(this.product);

  final Product product;
  bool saved = false;

  @override
  Future<List<WishlistEntry>> load(String userId) async => [
    if (saved) WishlistEntry(product.id, product),
  ];

  @override
  Future<void> setSaved(String userId, String id, bool saved) async {
    this.saved = saved;
  }
}

void main() {
  for (final width in [320.0, 920.0]) {
    testWidgets('catalog to saved product and back at width $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final product = Product(
        id: 'coat',
        sellerId: 'seller',
        sellerName: 'Penjual',
        categoryName: 'Fashion',
        searchKeywords: const [],
        images: const [],
        categoryId: 'fashion',
        title: 'Jaket preloved',
        description: '',
        price: 75000,
        size: 'M',
        condition: 'good',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      final repo = TestWishlistRepository(product);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              appBar: AppBar(actions: const [WishlistLink()]),
              body: Center(
                child: SizedBox(
                  width: 150,
                  height: 242,
                  child: ProductCard(
                    product: product,
                    wishlistAction: WishlistButton(
                      id: product.id,
                      product: product,
                    ),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/wishlist',
            builder: (context, state) => const WishlistPage(),
          ),
          GoRoute(
            path: '/product/:id',
            builder: (context, state) => Scaffold(
              appBar: AppBar(
                title: const Text('Detail'),
                actions: [
                  WishlistButton(
                    id: state.pathParameters['id']!,
                    product: product,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            wishlistAccountProvider.overrideWithValue('buyer'),
            wishlistRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
      await tester.tap(find.byTooltip('Simpan ke Wishlist'));
      await tester.pumpAndSettle();
      expect(repo.saved, isTrue);
      await tester.tap(find.byTooltip('Wishlist, 1 produk'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 75.000'), findsOneWidget);
      await tester.tap(find.text('Jaket preloved'));
      await tester.pumpAndSettle();
      expect(find.text('Detail'), findsOneWidget);
      await tester.tap(find.byTooltip('Hapus dari Wishlist'));
      await tester.pumpAndSettle();
      expect(repo.saved, isFalse);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Jelajahi produk'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
