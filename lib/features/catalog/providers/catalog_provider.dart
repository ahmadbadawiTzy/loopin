import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../report/providers/blocked_users_provider.dart';
import '../data/catalog_repository.dart';
import '../models/category.dart';
import '../models/product.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return SupabaseCatalogRepository();
});

final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final repo = ref.watch(catalogRepositoryProvider);
  return repo.getCategories();
});

class CatalogFilterState {
  final String? categoryId;
  final List<String> sizes;
  final int? minPrice;
  final int? maxPrice;
  final String sortBy;
  final bool goodCondition;

  const CatalogFilterState({
    this.categoryId,
    this.sizes = const [],
    this.minPrice,
    this.maxPrice,
    this.sortBy = 'latest',
    this.goodCondition = false,
  });

  bool get hasActiveFilter =>
      (categoryId != null && categoryId != 'all') ||
      sizes.isNotEmpty ||
      minPrice != null ||
      maxPrice != null ||
      sortBy != 'latest' ||
      goodCondition;

  CatalogFilterState copyWith({
    String? categoryId,
    List<String>? sizes,
    int? minPrice,
    int? maxPrice,
    String? sortBy,
    bool? goodCondition,
    bool clearCategory = false,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
  }) {
    return CatalogFilterState(
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      sizes: sizes ?? this.sizes,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      sortBy: sortBy ?? this.sortBy,
      goodCondition: goodCondition ?? this.goodCondition,
    );
  }
}

class CatalogFilterNotifier extends Notifier<CatalogFilterState> {
  @override
  CatalogFilterState build() => const CatalogFilterState();

  void setCategory(String? categoryId) {
    state = state.copyWith(
      categoryId: categoryId,
      clearCategory: categoryId == null,
    );
  }

  void toggleSize(String size) {
    final current = List<String>.from(state.sizes);
    if (current.contains(size)) {
      current.remove(size);
    } else {
      current.add(size);
    }
    state = state.copyWith(sizes: current);
  }

  void setPriceRange(int? min, int? max) {
    state = state.copyWith(
      minPrice: min,
      maxPrice: max,
      clearMinPrice: min == null,
      clearMaxPrice: max == null,
    );
  }

  void setSortBy(String sortBy) {
    state = state.copyWith(sortBy: sortBy);
  }

  void setSizes(List<String> sizes) {
    state = state.copyWith(sizes: sizes);
  }

  void setGoodCondition(bool value) {
    state = state.copyWith(goodCondition: value);
  }

  void reset() {
    state = const CatalogFilterState();
  }
}

final catalogFilterProvider =
    NotifierProvider<CatalogFilterNotifier, CatalogFilterState>(
      CatalogFilterNotifier.new,
    );

final catalogProductsProvider = FutureProvider<PaginatedProducts>((ref) async {
  final repo = ref.watch(catalogRepositoryProvider);
  final filter = ref.watch(catalogFilterProvider);
  final blockedIds = ref.watch(blockedSellerIdsProvider);

  final result = await repo.getPublicProducts(
    categoryId: filter.categoryId,
    sizes: filter.sizes.isNotEmpty ? filter.sizes : null,
    minPrice: filter.minPrice,
    maxPrice: filter.maxPrice,
    sortBy: filter.sortBy,
    conditions: filter.goodCondition ? const ['good', 'like_new'] : null,
  );
  if (blockedIds.isEmpty) return result;
  return PaginatedProducts(
    products: result.products
        .where((p) => !blockedIds.contains(p.sellerId))
        .toList(),
    hasMore: result.hasMore,
  );
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

final searchResultsProvider = FutureProvider<List<Product>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.trim().length < 2) return const [];
  final repo = ref.watch(catalogRepositoryProvider);
  final filter = ref.watch(catalogFilterProvider);
  final blockedIds = ref.watch(blockedSellerIdsProvider);
  final result = await repo.getPublicProducts(
    keyword: query,
    categoryId: filter.categoryId,
    sizes: filter.sizes,
    minPrice: filter.minPrice,
    maxPrice: filter.maxPrice,
    sortBy: filter.sortBy,
    conditions: filter.goodCondition ? const ['good', 'like_new'] : null,
    limit: 30,
  );
  if (blockedIds.isEmpty) return result.products;
  return result.products
      .where((p) => !blockedIds.contains(p.sellerId))
      .toList();
});

final productDetailProvider = FutureProvider.family<Product?, String>((
  ref,
  productId,
) async {
  final repo = ref.watch(catalogRepositoryProvider);
  return repo.getProductById(productId);
});
