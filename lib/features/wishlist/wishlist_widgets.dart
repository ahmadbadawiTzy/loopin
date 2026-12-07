import '../../core/widgets/loopin_brand.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/router/route_names.dart';
import '../catalog/models/product.dart';
import '../catalog/presentation/widgets/product_card.dart';
import '../report/providers/blocked_users_provider.dart';
import 'wishlist_provider.dart';

class WishlistLink extends ConsumerWidget {
  const WishlistLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(wishlistAccountProvider);
    final count = id == null
        ? 0
        : ref.watch(wishlistStoreProvider(id).select((store) => store.count));
    return IconButton(
      tooltip: count == 0 ? 'Wishlist' : 'Wishlist, $count produk',
      onPressed: () => context.push(AppRoutes.wishlist),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.favorite_border),
      ),
    );
  }
}

class WishlistButton extends ConsumerWidget {
  final String id;
  final Product? product;

  const WishlistButton({super.key, required this.id, this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(wishlistAccountProvider);
    final (saved, pending, loading) = userId == null
        ? (false, false, false)
        : ref.watch(
            wishlistStoreProvider(userId).select(
              (store) => (store.contains(id), store.pending(id), store.loading),
            ),
          );
    return IconButton.filledTonal(
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: saved ? AppColors.primaryDeep : AppColors.textPrimary,
      ),
      tooltip: saved ? 'Hapus dari Wishlist' : 'Simpan ke Wishlist',
      onPressed: pending || loading
          ? null
          : () async {
              if (userId == null) {
                await context.push(AppRoutes.login);
                return;
              }
              final store = ref.read(wishlistStoreProvider(userId));
              if (!store.ready) {
                await store.reload();
                if (!store.ready) {
                  if (context.mounted) {
                    _message(context, 'Wishlist gagal dimuat. Coba lagi.');
                  }
                  return;
                }
              }
              final next = !store.contains(id);
              try {
                final changed = await store.setSaved(
                  id,
                  next,
                  product: product,
                );
                if (changed && context.mounted) {
                  _message(
                    context,
                    next ? 'Disimpan ke Wishlist' : 'Dihapus dari Wishlist',
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  _message(context, 'Wishlist gagal diperbarui. Coba lagi.');
                }
              }
            },
      icon: pending
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(saved ? Icons.favorite : Icons.favorite_border),
    );
  }

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class WishlistPage extends ConsumerWidget {
  const WishlistPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(wishlistAccountProvider);
    final store = id == null ? null : ref.watch(wishlistStoreProvider(id));
    final blockedIds = ref.watch(blockedSellerIdsProvider);
    final entries = (store?.entries ?? [])
        .where(
          (e) => e.product == null || !blockedIds.contains(e.product!.sellerId),
        )
        .toList();
    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Wishlist')),
      body: SafeArea(
        child: store == null
            ? const SizedBox.shrink()
            : store.loading && !store.ready
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: store.reload,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (store.error != null)
                      SliverToBoxAdapter(
                        child: ListTile(
                          title: const Text('Wishlist gagal dimuat'),
                          trailing: TextButton(
                            onPressed: store.reload,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      ),
                    if (entries.isEmpty && store.error == null)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.favorite_border, size: 40),
                                const SizedBox(height: 12),
                                const Text(
                                  'Simpan produk favorit untuk menemukannya di sini.',
                                  textAlign: TextAlign.center,
                                ),
                                TextButton(
                                  onPressed: () =>
                                      context.go(AppRoutes.explore),
                                  child: const Text('Jelajahi produk'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverGrid.builder(
                        gridDelegate: ProductCard.gridDelegate(context),
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final product = entry.product;
                          final button = WishlistButton(
                            id: entry.id,
                            product: product,
                          );
                          if (product == null) {
                            return Card(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Produk tidak tersedia',
                                    textAlign: TextAlign.center,
                                  ),
                                  button,
                                ],
                              ),
                            );
                          }
                          return ProductCard(
                            product: product,
                            wishlistAction: button,
                            onTap: () => context.push('/product/${product.id}'),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
