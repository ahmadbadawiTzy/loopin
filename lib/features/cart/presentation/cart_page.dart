import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/cart_repository.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  final Set<String> _selectedProductIds = {};

  @override
  Widget build(BuildContext context) {
    final cartAsync = ref.watch(cartItemsProvider);
    final user = ref.watch(authStateProvider).asData?.value;

    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Keranjang Belanja')),
      body: ResponsiveContainer(
        child: cartAsync.when(
          loading: () => const LoadingView(message: 'Memuat keranjang...'),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(cartItemsProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return EmptyView(
                message: 'Keranjang belanja kamu masih kosong.',
                icon: Icons.shopping_cart_outlined,
                buttonText: 'Jelajahi Produk',
                onButtonPressed: () => context.go(AppRoutes.explore),
              );
            }

            // Kelompokkan berdasarkan sellerId
            final grouped = <String, List<CartItem>>{};
            for (final item in items) {
              grouped.putIfAbsent(item.product.sellerId, () => []).add(item);
            }

            final selectedAvailable = items
                .where(
                  (i) =>
                      i.isAvailableForCheckout &&
                      _selectedProductIds.contains(i.product.id),
                )
                .toList();
            final selectedSubtotal = selectedAvailable.fold<int>(
              0,
              (sum, i) => sum + i.product.price,
            );

            return Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async => ref.invalidate(cartItemsProvider),
                    child: ListView(
                      padding: const EdgeInsets.all(AppSizes.s16),
                      children: grouped.entries.map((entry) {
                        final sellerItems = entry.value;
                        final sellerName =
                            sellerItems.first.product.sellerName.isNotEmpty
                            ? sellerItems.first.product.sellerName
                            : 'Penjual Loopin';
                        return Container(
                          margin: const EdgeInsets.only(bottom: AppSizes.s14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radius,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.storefront_outlined,
                                      size: 18,
                                      color: AppColors.primaryDeep,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      sellerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(
                                height: 1,
                                color: AppColors.borderLight,
                              ),
                              ...sellerItems.map((item) {
                                final p = item.product;
                                final available = item.isAvailableForCheckout;
                                final checked =
                                    available &&
                                    _selectedProductIds.contains(p.id);

                                return ListTile(
                                  leading: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: checked,
                                        activeColor: AppColors.primaryDeep,
                                        onChanged: available
                                            ? (val) {
                                                setState(() {
                                                  if (val == true) {
                                                    _selectedProductIds.add(
                                                      p.id,
                                                    );
                                                  } else {
                                                    _selectedProductIds.remove(
                                                      p.id,
                                                    );
                                                  }
                                                });
                                              }
                                            : null,
                                      ),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: SizedBox(
                                          width: 48,
                                          height: 48,
                                          child: p.primaryImageUrl != null
                                              ? CachedNetworkImage(
                                                  imageUrl: p.primaryImageUrl!,
                                                  fit: BoxFit.cover,
                                                  memCacheWidth: 192,
                                                )
                                              : Container(
                                                  color: AppColors.borderLight,
                                                  child: const Icon(
                                                    Icons.checkroom,
                                                    size: 20,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  title: Text(
                                    p.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                      color: available
                                          ? AppColors.textPrimary
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        CurrencyFormatter.format(p.price),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primaryDeep,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (!available)
                                        const Text(
                                          'Sudah terjual atau terkunci checkout lain',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.error,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.error,
                                      size: 20,
                                    ),
                                    onPressed: user == null
                                        ? null
                                        : () async {
                                            try {
                                              await ref
                                                  .read(cartRepositoryProvider)
                                                  .removeFromCart(
                                                    userId: user.uid,
                                                    productId: p.id,
                                                  );
                                              if (!context.mounted) return;
                                              setState(() {
                                                _selectedProductIds.remove(
                                                  p.id,
                                                );
                                              });
                                              ref.invalidate(cartItemsProvider);
                                            } catch (e) {
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(e.toString()),
                                                  backgroundColor:
                                                      AppColors.error,
                                                ),
                                              );
                                            }
                                          },
                                  ),
                                  onTap: () => context.push('/product/${p.id}'),
                                );
                              }),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${selectedAvailable.length} produk dipilih',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.format(selectedSubtotal),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: selectedAvailable.isEmpty
                              ? null
                              : () {
                                  context.push(
                                    AppRoutes.checkout,
                                    extra: selectedAvailable
                                        .map((e) => e.product)
                                        .toList(),
                                  );
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                          ),
                          child: const Text(
                            'Checkout',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
