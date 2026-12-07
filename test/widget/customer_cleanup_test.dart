import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopin/core/router/route_names.dart';
import 'package:loopin/core/widgets/main_shell.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/catalog/data/catalog_repository.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/catalog/presentation/home_page.dart';
import 'package:loopin/features/catalog/providers/catalog_provider.dart';
import 'package:loopin/features/order/models/order.dart';
import 'package:loopin/features/order/presentation/checkout_page.dart';
import 'package:loopin/features/order/presentation/my_orders_page.dart';
import 'package:loopin/features/order/providers/order_provider.dart';
import 'package:loopin/features/product/presentation/add_product_page.dart';
import 'package:loopin/features/wishlist/wishlist_provider.dart';
import 'package:loopin/features/wishlist/wishlist_store.dart';

class _FakeWishlistRepo implements WishlistRepository {
  @override
  Future<List<WishlistEntry>> load(String userId) async => const [];

  @override
  Future<void> setSaved(String userId, String id, bool saved) async {}
}

Product _sampleProduct() {
  final now = DateTime(2026, 12, 1);
  return Product(
    id: 'prod-1',
    sellerId: 'seller-1',
    sellerName: 'Toko Preloved',
    sellerCity: 'Bandung',
    title: 'Jaket Denim Uniqlo',
    description: 'Kondisi bagus, jarang dipakai.',
    categoryId: 'outer',
    categoryName: 'Outerwear',
    price: 100000,
    size: 'M',
    condition: 'good',
    status: 'available',
    moderationStatus: 'approved',
    images: const [],
    searchKeywords: const ['jaket'],
    createdAt: now,
    updatedAt: now,
  );
}

Order _sampleOrder(String id, String number, String status) {
  final now = DateTime(2026, 12, 1);
  return Order(
    id: id,
    orderNumber: number,
    productId: 'prod-1',
    buyerId: 'buyer-1',
    sellerId: 'seller-1',
    productTitle: 'Jaket Denim Uniqlo',
    productPrice: 100000,
    quantity: 1,
    subtotal: 100000,
    totalAmount: 117500,
    shippingAddress: 'Jl. Melati No. 1',
    paymentMethod: 'qris',
    status: status,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  testWidgets(
    'MainShell displays exactly 4 customer destinations: Beranda, Favorit, Pesanan, Profil',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) =>
                MainShell(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (_, _) =>
                        const Scaffold(body: Text('Tab Beranda')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/wishlist',
                    builder: (_, _) =>
                        const Scaffold(body: Text('Tab Favorit')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/orders',
                    builder: (_, _) =>
                        const Scaffold(body: Text('Tab Pesanan')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/profile',
                    builder: (_, _) => const Scaffold(body: Text('Tab Profil')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Favorit'), findsOneWidget);
      expect(find.text('Pesanan'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Jelajah'), findsNothing);
      expect(find.text('Jual'), findsNothing);
      expect(find.text('Produk Saya'), findsNothing);
    },
  );

  testWidgets(
    'HomePage displays CatalogHero banner, products, and Mulai jual barang pushes AddProductPage with back button',
    (tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(path: AppRoutes.home, builder: (_, _) => const HomePage()),
          GoRoute(
            path: AppRoutes.sell,
            builder: (_, _) => const AddProductPage(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'buyer-1', email: 'buyer@loopin.id'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(null),
            ),
            categoriesProvider.overrideWith((ref) async => const []),
            catalogProductsProvider.overrideWith(
              (ref) async => PaginatedProducts(
                products: [_sampleProduct()],
                hasMore: false,
              ),
            ),
            wishlistRepositoryProvider.overrideWithValue(_FakeWishlistRepo()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('PRELOVED FINDS, NEW STORIES'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Jaket Denim Uniqlo'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Jaket Denim Uniqlo'), findsOneWidget);

      final sellButton = find.text('Mulai jual barang');
      await tester.scrollUntilVisible(
        sellButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(sellButton);
      await tester.pumpAndSettle();

      expect(find.byType(AddProductPage), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
    },
  );

  testWidgets(
    'MyOrdersPage groups customer orders into Berlangsung, Selesai, and Dibatalkan',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            buyerOrdersProvider.overrideWith(
              (ref) async => [
                _sampleOrder('o1', 'LPN-ACTIVE-1', 'waiting_payment'),
                _sampleOrder('o2', 'LPN-DONE-1', 'completed'),
                _sampleOrder('o3', 'LPN-CANCEL-1', 'cancelled'),
              ],
            ),
          ],
          child: const MaterialApp(home: MyOrdersPage()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Berlangsung'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(find.text('Pesanan Masuk (Penjual)'), findsNothing);

      expect(find.text('LPN-ACTIVE-1'), findsOneWidget);
      expect(find.text('LPN-DONE-1'), findsNothing);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(find.text('LPN-DONE-1'), findsOneWidget);

      await tester.tap(find.text('Dibatalkan'));
      await tester.pumpAndSettle();
      expect(find.text('LPN-CANCEL-1'), findsOneWidget);
    },
  );

  testWidgets(
    'CheckoutPage uses manual payment options without Virtual Account and matches server total',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(null),
            ),
          ],
          child: MaterialApp(home: CheckoutPage(products: [_sampleProduct()])),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Virtual Account (VA)'), findsNothing);
      expect(find.text('Diskon'), findsNothing);
      expect(find.text('Rp 117.500'), findsOneWidget);
    },
  );
  testWidgets('checkout loads the signed-in buyer address only', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'checkout_shipping_address': 'Alamat akun sebelumnya',
      'buyer-2.checkout_shipping_address': 'Alamat pengguna lain',
      'buyer-1.checkout_shipping_address': 'Alamat pembeli aktif',
    });
    final profile = UserProfile(
      uid: 'buyer-1',
      fullName: 'Pembeli Aktif',
      email: 'buyer@example.test',
      role: 'user',
      accountStatus: 'active',
      createdAt: DateTime(2026, 12, 7),
      updatedAt: DateTime(2026, 12, 7),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWith(
            (ref) => Stream.value(profile),
          ),
        ],
        child: MaterialApp(home: CheckoutPage(products: [_sampleProduct()])),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alamat pembeli aktif'), findsOneWidget);
    expect(find.text('Alamat akun sebelumnya'), findsNothing);
    expect(find.text('Alamat pengguna lain'), findsNothing);
  });
}
