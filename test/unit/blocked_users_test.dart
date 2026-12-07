import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/catalog/data/catalog_repository.dart';
import 'package:loopin/features/catalog/models/category.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/catalog/providers/catalog_provider.dart';
import 'package:loopin/features/report/data/blocked_users_store.dart';
import 'package:loopin/features/report/providers/blocked_users_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCatalogRepository implements CatalogRepository {
  _FakeCatalogRepository(this.items);

  final List<Product> items;

  @override
  Future<List<Category>> getCategories() async => const [];

  @override
  Future<Product?> getProductById(String id) async =>
      items.where((p) => p.id == id).firstOrNull;

  @override
  Future<PaginatedProducts> getPublicProducts({
    String? categoryId,
    String? keyword,
    List<String>? conditions,
    List<String>? sizes,
    int? minPrice,
    int? maxPrice,
    String sortBy = 'latest',
    int offset = 0,
    int limit = 20,
  }) async {
    return PaginatedProducts(products: items, hasMore: false);
  }
}

Product _sampleProduct(String id, String sellerId, String title) {
  final now = DateTime(2026, 12, 1);
  return Product(
    id: id,
    sellerId: sellerId,
    sellerName: 'Penjual $sellerId',
    title: title,
    description: 'Deskripsi $title',
    categoryId: 'top',
    categoryName: 'Atasan',
    price: 75000,
    size: 'M',
    condition: 'good',
    status: 'available',
    moderationStatus: 'approved',
    images: const [],
    searchKeywords: const [],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('BlockedUsersStore blocks and unblocks sellers per user', () async {
    final store = BlockedUsersStore();

    expect(await store.load('user-a'), isEmpty);

    await store.blockSeller(
      'user-a',
      sellerId: 'seller-1',
      sellerName: 'Toko Preloved A',
    );
    await store.blockSeller(
      'user-a',
      sellerId: 'seller-1',
      sellerName: 'Toko Preloved A',
    );

    final listA = await store.load('user-a');
    expect(listA, hasLength(1));
    expect(listA.first.sellerId, 'seller-1');
    expect(await store.load('user-b'), isEmpty);

    final afterUnblock = await store.unblockSeller('user-a', 'seller-1');
    expect(afterUnblock, isEmpty);
  });

  test('catalogProductsProvider and searchResultsProvider hide products from blocked sellers', () async {
    final container = ProviderContainer(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(
          _FakeCatalogRepository([
            _sampleProduct('p1', 'seller-1', 'Jaket Denim'),
            _sampleProduct('p2', 'seller-2', 'Kemeja Linen'),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.listen(blockedUsersProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);

    final initial = await container.read(catalogProductsProvider.future);
    expect(initial.products.map((p) => p.id), ['p1', 'p2']);

    await container
        .read(blockedUsersProvider.notifier)
        .blockSeller(sellerId: 'seller-1', sellerName: 'Penjual 1');

    final filtered = await container.read(catalogProductsProvider.future);
    expect(filtered.products.map((p) => p.id), ['p2']);

    container.read(searchQueryProvider.notifier).setQuery('Denim');
    final searchFiltered = await container.read(searchResultsProvider.future);
    expect(searchFiltered.map((p) => p.id), ['p2']);

    await container
        .read(blockedUsersProvider.notifier)
        .unblockSeller('seller-1');

    final restored = await container.read(catalogProductsProvider.future);
    expect(restored.products.map((p) => p.id), ['p1', 'p2']);
  });

  test('blockedUsersProvider isolates block list across account switches', () async {
    final authController = StreamController<AppAuthUser?>.broadcast();
    addTearDown(authController.close);

    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => authController.stream),
      ],
    );
    addTearDown(container.dispose);

    container.listen(blockedUsersProvider, (_, _) {});

    authController.add(const AppAuthUser(uid: 'user-a', email: 'a@test.com'));
    await Future<void>.delayed(Duration.zero);

    await container
        .read(blockedUsersProvider.notifier)
        .blockSeller(sellerId: 'seller-1', sellerName: 'Penjual 1');
    expect(container.read(blockedSellerIdsProvider), {'seller-1'});

    // Logout & login sebagai user-b -> tidak boleh membawa daftar blokir user-a
    authController.add(const AppAuthUser(uid: 'user-b', email: 'b@test.com'));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(blockedSellerIdsProvider), isEmpty);
  });
}
