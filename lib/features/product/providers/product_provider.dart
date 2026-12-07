import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/product_repository.dart';
import '../../catalog/models/product.dart';
import '../../catalog/providers/catalog_provider.dart';
import '../../auth/providers/auth_provider.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return SupabaseProductRepository();
});

class MyProductsFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all'; // 'all', 'available', 'sold', 'hidden'

  void setFilter(String filter) {
    state = filter;
  }
}

final myProductsFilterProvider =
    NotifierProvider<MyProductsFilterNotifier, String>(
      MyProductsFilterNotifier.new,
    );

final myProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  final authUser = ref.watch(authStateProvider).asData?.value;
  if (authUser == null) return const [];

  final filter = ref.watch(myProductsFilterProvider);
  final repo = ref.watch(productRepositoryProvider);

  return repo.getMyProducts(
    authUser.uid,
    filterStatus: filter == 'all' ? null : filter,
  );
});

class ProductController extends AsyncNotifier<void> {
  late final ProductRepository _repo;

  @override
  FutureOr<void> build() {
    _repo = ref.watch(productRepositoryProvider);
  }

  Future<ProductImage> uploadPhoto({
    required File file,
    required String sellerId,
    required String productId,
    required int sortOrder,
  }) async {
    return _repo.uploadPhoto(
      file: file,
      sellerId: sellerId,
      productId: productId,
      sortOrder: sortOrder,
    );
  }

  void _invalidateProductViews([String? productId]) {
    ref.invalidate(myProductsProvider);
    ref.invalidate(catalogProductsProvider);
    ref.invalidate(searchResultsProvider);
    if (productId != null) {
      ref.invalidate(productDetailProvider(productId));
    }
  }

  Future<void> createProduct(Product product) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repo.createProduct(product));
    if (state.hasError) {
      throw state.error!;
    }
    _invalidateProductViews();
  }

  Future<void> updateProduct(
    Product product, {
    required bool isContentChanged,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.updateProduct(product, isContentChanged: isContentChanged),
    );
    if (state.hasError) {
      throw state.error!;
    }
    _invalidateProductViews(product.id);
  }

  Future<void> updateAvailabilityStatus({
    required String productId,
    required String newStatus,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.updateAvailabilityStatus(
        productId: productId,
        newStatus: newStatus,
      ),
    );
    if (state.hasError) {
      throw state.error!;
    }
    _invalidateProductViews(productId);
  }

  Future<void> deleteProduct({
    required String productId,
    required List<ProductImage> images,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.deleteProduct(productId: productId, images: images),
    );
    if (state.hasError) {
      throw state.error!;
    }
    _invalidateProductViews(productId);
  }
}

final productControllerProvider =
    AsyncNotifierProvider<ProductController, void>(ProductController.new);
