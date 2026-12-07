import '../../../core/widgets/loopin_brand.dart';

import '../../wishlist/wishlist_widgets.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/route_names.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../chat/data/chat_repository.dart';
import '../providers/catalog_provider.dart';
import 'widgets/product_card.dart';
import 'widgets/catalog_hero.dart';
import 'widgets/catalog_quick_filters.dart';
import 'widgets/catalog_categories.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final userProfile = ref.watch(currentUserProfileProvider).asData?.value;
    final categoriesAsync = ref.watch(categoriesProvider);
    final productsAsync = ref.watch(catalogProductsProvider);
    final activeFilter = ref.watch(catalogFilterProvider);

    return Scaffold(
      appBar: LoopinAppBar(
        actions: [
          if (authState.asData?.value == null)
            Padding(
              padding: const EdgeInsets.only(right: AppSizes.s12),
              child: TextButton.icon(
                icon: const Icon(Icons.login, size: 16),
                label: const Text(
                  AppStrings.loginButton,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                ),
                onPressed: () => context.push(AppRoutes.login),
              ),
            )
          else ...[
            IconButton(
              icon: Badge.count(
                count: ref.watch(unreadNotificationsCountProvider),
                isLabelVisible: ref.watch(unreadNotificationsCountProvider) > 0,
                child: const Icon(Icons.notifications_outlined),
              ),
              tooltip: 'Notifikasi',
              onPressed: () => context.push(AppRoutes.notifications),
            ),
            IconButton(
              icon: Badge.count(
                count: ref.watch(unreadChatCountProvider),
                isLabelVisible: ref.watch(unreadChatCountProvider) > 0,
                child: const Icon(Icons.chat_bubble_outline),
              ),
              tooltip: 'Percakapan',
              onPressed: () => context.push(AppRoutes.chatList),
            ),
            IconButton(
              icon: const Icon(Icons.shopping_cart_outlined),
              tooltip: 'Keranjang',
              onPressed: () => context.push(AppRoutes.cart),
            ),
            Padding(
              padding: const EdgeInsets.only(
                right: AppSizes.s12,
                left: AppSizes.s4,
              ),
              child: GestureDetector(
                onTap: () => context.go(AppRoutes.profile),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primarySoft,
                  backgroundImage:
                      (userProfile?.avatarUrl != null &&
                          userProfile!.avatarUrl!.isNotEmpty)
                      ? CachedNetworkImageProvider(userProfile.avatarUrl!)
                      : null,
                  child:
                      (userProfile?.avatarUrl == null ||
                          userProfile!.avatarUrl!.isEmpty)
                      ? Text(
                          userProfile?.fullName.isNotEmpty == true
                              ? userProfile!.fullName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDeep,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
      body: ResponsiveContainer(
        maxWidth: 1180,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(categoriesProvider);
            ref.invalidate(catalogProductsProvider);
          },
          child: CustomScrollView(
            slivers: [
              // Search Bar (langsung buka halaman pencarian & filter)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.s14,
                    vertical: AppSizes.s12,
                  ),
                  child: InkWell(
                    onTap: () => context.push(AppRoutes.explore),
                    borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.s16,
                        vertical: AppSizes.s12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusFull,
                        ),
                        border: Border.all(
                          color: AppColors.border,
                          width: AppSizes.borderStandard,
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.primaryDeep,
                          ),
                          SizedBox(width: AppSizes.s10),
                          Expanded(
                            child: Text(
                              AppStrings.searchHint,
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.tune_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: CatalogHero(
                    onExplore: () => context.push(AppRoutes.explore),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: categoriesAsync.when(
                    data: (categories) => CatalogCategories(
                      categories: categories,
                      selectedId: activeFilter.categoryId,
                      onSelected: ref
                          .read(catalogFilterProvider.notifier)
                          .setCategory,
                    ),
                    loading: () => const SizedBox(height: 68),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: _CatalogHeading('Temuan terbaru'),
              ),
              const SliverToBoxAdapter(child: CatalogQuickFilters()),
              productsAsync.when(
                data: (paginated) {
                  final products = paginated.products;
                  if (products.isEmpty) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyView(
                        message: AppStrings.noProductsFound,
                        icon: Icons.checkroom_outlined,
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.s14,
                      vertical: AppSizes.s8,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: ProductCard.gridDelegate(context),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = products[index];
                        return ProductCard(
                          product: product,
                          wishlistAction: WishlistButton(
                            id: product.id,
                            product: product,
                          ),
                          onTap: () {
                            context.push('/product/${product.id}');
                          },
                        );
                      }, childCount: products.length),
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: LoadingView(message: 'Memuat pakaian preloved...'),
                ),
                error: (error, _) => SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(catalogProductsProvider),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 20, 14, 24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1D7),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Barang baikmu bisa jadi favorit orang lain.',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Jual barang preloved yang masih layak pakai.',
                          ),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.textPrimary,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => context.push(AppRoutes.sell),
                            icon: const Icon(Icons.arrow_outward, size: 16),
                            iconAlignment: IconAlignment.end,
                            label: const Text('Mulai jual barang'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogHeading extends StatelessWidget {
  const _CatalogHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 20, 14, 10),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.5),
    ),
  );
}
