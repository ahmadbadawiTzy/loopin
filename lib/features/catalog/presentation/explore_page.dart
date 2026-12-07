import '../../../core/widgets/loopin_brand.dart';

import '../../wishlist/wishlist_widgets.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../providers/catalog_provider.dart';
import 'widgets/filter_bottom_sheet.dart';
import 'widgets/product_card.dart';
import 'widgets/catalog_quick_filters.dart';

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key});

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceMs),
      () {
        ref.read(searchQueryProvider.notifier).setQuery(value);
      },
    );
  }

  void _openFilter() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FilterBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(searchQueryProvider);
    final isSearching = searchQuery.trim().length >= 2;
    final activeFilter = ref.watch(catalogFilterProvider);

    return Scaffold(
      appBar: LoopinAppBar(
        actions: const [WishlistLink()],
        title: const Text(
          AppStrings.navExplore,
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 1180,
        child: Column(
          children: [
            // Search Bar & Filter Button
            Padding(
              padding: const EdgeInsets.all(AppSizes.s14),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: AppStrings.searchHint,
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppColors.primaryDeep,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  ref
                                      .read(searchQueryProvider.notifier)
                                      .setQuery('');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.s14,
                          vertical: AppSizes.s12,
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.s8),
                  InkWell(
                    onTap: _openFilter,
                    borderRadius: BorderRadius.circular(AppSizes.radius),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.s14,
                      ),
                      decoration: BoxDecoration(
                        color: activeFilter.hasActiveFilter
                            ? AppColors.primary
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSizes.radius),
                        border: Border.all(
                          color: activeFilter.hasActiveFilter
                              ? AppColors.primary
                              : AppColors.border,
                          width: AppSizes.borderStandard,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryDeep.withValues(
                              alpha: 0.04,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            size: 18,
                            color: activeFilter.hasActiveFilter
                                ? AppColors.textOnPrimary
                                : AppColors.primaryDeep,
                          ),
                          const SizedBox(width: AppSizes.s6),
                          Text(
                            'Filter',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: activeFilter.hasActiveFilter
                                  ? AppColors.textOnPrimary
                                  : AppColors.primaryDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const CatalogQuickFilters(),

            // Active Filter Chips
            if (activeFilter.hasActiveFilter)
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSizes.s14,
                  right: AppSizes.s14,
                  bottom: AppSizes.s8,
                ),
                child: SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      if (activeFilter.categoryId != null &&
                          activeFilter.categoryId != 'all')
                        Padding(
                          padding: const EdgeInsets.only(right: AppSizes.s6),
                          child: Chip(
                            label: Text(
                              'Kategori: ${ref.watch(categoriesProvider).asData?.value.where((c) => c.id == activeFilter.categoryId).map((c) => c.name).firstOrNull ?? activeFilter.categoryId}',
                            ),
                            onDeleted: () {
                              ref
                                  .read(catalogFilterProvider.notifier)
                                  .setCategory(null);
                              ref.invalidate(catalogProductsProvider);
                            },
                          ),
                        ),
                      ...activeFilter.sizes.map(
                        (size) => Padding(
                          padding: const EdgeInsets.only(right: AppSizes.s6),
                          child: Chip(
                            label: Text('Ukuran: ${size.toUpperCase()}'),
                            onDeleted: () {
                              ref
                                  .read(catalogFilterProvider.notifier)
                                  .toggleSize(size);
                              ref.invalidate(catalogProductsProvider);
                            },
                          ),
                        ),
                      ),
                      if (activeFilter.minPrice != null ||
                          activeFilter.maxPrice != null)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSizes.s6),
                          child: Chip(
                            label: Text(
                              'Harga: ${activeFilter.minPrice != null ? CurrencyFormatter.format(activeFilter.minPrice!) : '0'} - ${activeFilter.maxPrice != null ? CurrencyFormatter.format(activeFilter.maxPrice!) : 'Max'}',
                            ),
                            onDeleted: () {
                              ref
                                  .read(catalogFilterProvider.notifier)
                                  .setPriceRange(null, null);
                              ref.invalidate(catalogProductsProvider);
                            },
                          ),
                        ),
                      if (activeFilter.sortBy != 'latest')
                        Padding(
                          padding: const EdgeInsets.only(right: AppSizes.s6),
                          child: Chip(
                            label: Text(
                              activeFilter.sortBy == 'price_asc'
                                  ? 'Harga Termurah'
                                  : 'Harga Termahal',
                            ),
                            onDeleted: () {
                              ref
                                  .read(catalogFilterProvider.notifier)
                                  .setSortBy('latest');
                              ref.invalidate(catalogProductsProvider);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // Product Grid Content
            Expanded(
              child: isSearching
                  ? _buildSearchResults(ref)
                  : _buildFilteredCatalog(ref),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(WidgetRef ref) {
    final searchAsync = ref.watch(searchResultsProvider);

    return searchAsync.when(
      data: (products) {
        if (products.isEmpty) {
          return const EmptyView(
            message: 'Tidak ditemukan pakaian dengan kata kunci tersebut.',
            icon: Icons.search_off,
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(AppSizes.s14),
          gridDelegate: ProductCard.gridDelegate(context),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return ProductCard(
              product: product,
              wishlistAction: WishlistButton(id: product.id, product: product),
              onTap: () => context.push('/product/${product.id}'),
            );
          },
        );
      },
      loading: () => const LoadingView(message: 'Mencari pakaian...'),
      error: (err, _) => ErrorView(
        message: err.toString(),
        onRetry: () => ref.invalidate(searchResultsProvider),
      ),
    );
  }

  Widget _buildFilteredCatalog(WidgetRef ref) {
    final catalogAsync = ref.watch(catalogProductsProvider);

    return catalogAsync.when(
      data: (paginated) {
        final products = paginated.products;
        if (products.isEmpty) {
          return EmptyView(
            message: AppStrings.noProductsFound,
            buttonText: 'Reset Filter',
            onButtonPressed: () {
              ref.read(catalogFilterProvider.notifier).reset();
              ref.invalidate(catalogProductsProvider);
            },
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(catalogProductsProvider);
          },
          child: GridView.builder(
            padding: const EdgeInsets.all(AppSizes.s14),
            gridDelegate: ProductCard.gridDelegate(context),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return ProductCard(
                product: product,
                wishlistAction: WishlistButton(
                  id: product.id,
                  product: product,
                ),
                onTap: () => context.push('/product/${product.id}'),
              );
            },
          ),
        );
      },
      loading: () => const LoadingView(message: 'Memuat katalog...'),
      error: (err, _) => ErrorView(
        message: err.toString(),
        onRetry: () => ref.invalidate(catalogProductsProvider),
      ),
    );
  }
}
