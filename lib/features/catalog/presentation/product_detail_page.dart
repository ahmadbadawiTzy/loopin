import '../../../core/widgets/loopin_brand.dart';

import '../../wishlist/wishlist_widgets.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/data/cart_repository.dart';
import '../../chat/data/chat_repository.dart';
import '../../report/providers/blocked_users_provider.dart';
import '../models/product.dart';
import '../providers/catalog_provider.dart';

class ProductDetailPage extends ConsumerStatefulWidget {
  final String productId;

  const ProductDetailPage({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  int _activePhotoIndex = 0;

  void _handleBuyNow(Product product) {
    final authUser = ref.read(authStateProvider).asData?.value;
    if (authUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masuk terlebih dahulu untuk membeli pakaian.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.push(AppRoutes.login);
      return;
    }

    final profile = ref.read(currentUserProfileProvider).asData?.value;
    if (profile?.role == AppConstants.roleAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akun admin tidak diperkenankan melakukan transaksi pembelian.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    context.push(AppRoutes.checkout, extra: [product]);
  }

  Future<void> _handleAddToCart(Product product) async {
    final authUser = ref.read(authStateProvider).asData?.value;
    if (authUser == null) {
      await context.push(AppRoutes.login);
      return;
    }
    final profile = ref.read(currentUserProfileProvider).asData?.value;
    if (profile?.role == AppConstants.roleAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akun admin tidak diperkenankan melakukan transaksi pembelian.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    try {
      await ref
          .read(cartRepositoryProvider)
          .addToCart(userId: authUser.uid, productId: product.id);
      ref.invalidate(cartItemsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produk ditambahkan ke Keranjang.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleInAppChat(Product product) async {
    final authUser = ref.read(authStateProvider).asData?.value;
    if (authUser == null) {
      await context.push(AppRoutes.login);
      return;
    }
    final profile = ref.read(currentUserProfileProvider).asData?.value;
    if (profile?.role == AppConstants.roleAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akun admin tidak diperkenankan mengirim pesan transaksi.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    try {
      final convId = await ref
          .read(chatRepositoryProvider)
          .getOrCreateConversation(
            productId: product.id,
            buyerId: authUser.uid,
            sellerId: product.sellerId,
          );
      if (mounted) await context.push('/chat/$convId');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _confirmBlockSeller(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Blokir Penjual'),
        content: Text(
          'Produk dari ${product.sellerName} akan disembunyikan dari katalog Anda. Anda dapat membuka blokir kapan saja melalui menu Profil.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textOnPrimary,
            ),
            child: const Text('Blokir'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref
        .read(blockedUsersProvider.notifier)
        .blockSeller(
          sellerId: product.sellerId,
          sellerName: product.sellerName,
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.sellerName} telah diblokir.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final currentUserId = ref.watch(authStateProvider).asData?.value?.uid;
    final loadedProduct = productAsync.asData?.value;
    final canModerateOther =
        loadedProduct != null &&
        (currentUserId == null || currentUserId != loadedProduct.sellerId);

    return Scaffold(
      appBar: LoopinAppBar(
        title: const Text('Detail Pakaian'),
        actions: [
          if (loadedProduct != null)
            WishlistButton(id: loadedProduct.id, product: loadedProduct),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Opsi lainnya',
            onSelected: (value) {
              if (value == 'report_product') {
                context.push(
                  AppRoutes.report,
                  extra: {
                    'targetType': 'product',
                    'productId': widget.productId,
                    'targetLabel': loadedProduct?.title ?? 'Produk',
                  },
                );
              } else if (value == 'report_seller' && loadedProduct != null) {
                context.push(
                  AppRoutes.report,
                  extra: {
                    'targetType': 'user',
                    'reportedUserId': loadedProduct.sellerId,
                    'targetLabel': loadedProduct.sellerName,
                  },
                );
              } else if (value == 'block_seller' && loadedProduct != null) {
                _confirmBlockSeller(loadedProduct);
              }
            },
            itemBuilder: (context) => [
              if (canModerateOther) ...[
                const PopupMenuItem(
                  value: 'report_product',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.flag_outlined),
                    title: Text(AppStrings.reportProduct),
                  ),
                ),
                const PopupMenuItem(
                  value: 'report_seller',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.report_gmailerrorred_outlined),
                    title: Text('Laporkan Penjual'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'block_seller',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.person_off_outlined,
                      color: AppColors.error,
                    ),
                    title: Text(
                      'Blokir Penjual',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      body: productAsync.when(
        data: (product) {
          if (product == null) {
            return const EmptyView(
              message: AppStrings.productUnavailable,
              icon: Icons.search_off,
            );
          }

          final isOwner =
              currentUserId != null && currentUserId == product.sellerId;
          final isBlocked =
              !isOwner &&
              ref.watch(
                blockedSellerIdsProvider.select(
                  (ids) => ids.contains(product.sellerId),
                ),
              );
          if (isBlocked) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.s24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceVariant,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.visibility_off_outlined,
                        size: 28,
                        color: AppColors.primaryDeep,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s12),
                    Text(
                      'Produk dari ${product.sellerName} disembunyikan karena Anda memblokir penjual ini.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSizes.s16),
                    OutlinedButton.icon(
                      onPressed: () => ref
                          .read(blockedUsersProvider.notifier)
                          .unblockSeller(product.sellerId),
                      icon: const Icon(Icons.lock_open_rounded, size: 18),
                      label: const Text('Buka Blokir Penjual'),
                    ),
                  ],
                ),
              ),
            );
          }

          final photos = product.images;

          return ResponsiveContainer(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Photo Carousel
                        if (photos.isNotEmpty)
                          SizedBox(
                            height: 320,
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(AppSizes.radiusLg),
                              ),
                              child: Stack(
                                children: [
                                  PageView.builder(
                                    itemCount: photos.length,
                                    onPageChanged: (idx) {
                                      setState(() => _activePhotoIndex = idx);
                                    },
                                    itemBuilder: (context, index) {
                                      return CachedNetworkImage(
                                        imageUrl: photos[index].downloadUrl,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        placeholder: (_, _) => const Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                        errorWidget: (_, _, _) => const Center(
                                          child: Icon(
                                            Icons.checkroom_rounded,
                                            size: 64,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  if (photos.length > 1)
                                    Positioned(
                                      bottom: 14,
                                      right: 16,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSizes.s10,
                                          vertical: AppSizes.s4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryDeep
                                              .withValues(alpha: 0.8),
                                          borderRadius: BorderRadius.circular(
                                            AppSizes.radiusFull,
                                          ),
                                        ),
                                        child: Text(
                                          '${_activePhotoIndex + 1}/${photos.length}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          )
                        else
                          Container(
                            height: 240,
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.vertical(
                                bottom: Radius.circular(AppSizes.radiusLg),
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.checkroom_rounded,
                                size: 64,
                                color: AppColors.primary,
                              ),
                            ),
                          ),

                        // Detail Information
                        Padding(
                          padding: const EdgeInsets.all(AppSizes.s16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Badges Status (jika pemilik melihat produknya)
                              if (isOwner)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSizes.s12,
                                  ),
                                  child: Row(
                                    children: [
                                      AppBadge(
                                        code: product.status,
                                        type: AppBadgeType.availability,
                                      ),
                                      const SizedBox(width: AppSizes.s8),
                                      AppBadge(
                                        code: product.moderationStatus,
                                        type: AppBadgeType.moderation,
                                      ),
                                    ],
                                  ),
                                ),

                              // Harga
                              Text(
                                CurrencyFormatter.format(product.price),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                              const SizedBox(height: AppSizes.s6),

                              // Judul
                              Text(
                                product.title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: AppSizes.s14),

                              // Tag Atribut: Kategori, Ukuran, Kondisi
                              Wrap(
                                spacing: AppSizes.s8,
                                runSpacing: AppSizes.s8,
                                children: [
                                  Chip(
                                    avatar: const Icon(
                                      Icons.category,
                                      size: 14,
                                    ),
                                    label: Text(product.categoryName),
                                  ),
                                  Chip(
                                    avatar: const Icon(
                                      Icons.straighten,
                                      size: 14,
                                    ),
                                    label: Text(
                                      'Ukuran: ${product.size.toUpperCase()}${product.sizeNote != null ? ' (${product.sizeNote})' : ''}',
                                    ),
                                  ),
                                  AppBadge(
                                    code: product.condition,
                                    type: AppBadgeType.condition,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSizes.s16),

                              // Catatan Kondisi / Minus
                              if (product.conditionNote != null &&
                                  product.conditionNote!.isNotEmpty) ...[
                                const Text(
                                  AppStrings.conditionNotes,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: AppSizes.s6),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(AppSizes.s10),
                                  decoration: BoxDecoration(
                                    color: AppColors.notesBg,
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radius,
                                    ),
                                    border: Border.all(
                                      color: AppColors.notesBorder,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    product.conditionNote!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.notesText,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSizes.s16),
                              ],

                              // Deskripsi
                              const Text(
                                AppStrings.description,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: AppSizes.s6),
                              Text(
                                product.description,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: AppSizes.s20),

                              // Info Penjual
                              Container(
                                padding: const EdgeInsets.all(AppSizes.s12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.radius,
                                  ),
                                  border: Border.all(
                                    color: AppColors.borderLight,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const CircleAvatar(
                                      backgroundColor: AppColors.borderMedium,
                                      child: Icon(
                                        Icons.person,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: AppSizes.s12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.sellerName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          if (product.sellerCity != null)
                                            Text(
                                              product.sellerCity!,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSizes.s24),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Action Bar (WhatsApp CTA)
                Container(
                  padding: const EdgeInsets.all(AppSizes.s14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: const Border(
                      top: BorderSide(
                        color: AppColors.border,
                        width: AppSizes.borderThin,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDeep.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  child: isOwner
                      ? AppButton(
                          text: 'Edit Produk Ini',
                          variant: AppButtonVariant.outline,
                          icon: Icons.edit,
                          onPressed: () =>
                              context.push('/product/${product.id}/edit'),
                        )
                      : product.status != AppConstants.statusAvailable
                      ? AppButton(
                          text: product.status == AppConstants.statusSold
                              ? 'Pakaian Sudah Terjual'
                              : 'Pakaian Tidak Tersedia',
                          variant: AppButtonVariant.outline,
                          onPressed: null,
                        )
                      : Row(
                          children: [
                            // Chat Penjual In-App
                            SizedBox(
                              width: 48,
                              height: AppSizes.minTouchTarget,
                              child: OutlinedButton(
                                onPressed: () => _handleInAppChat(product),
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  side: const BorderSide(
                                    color: AppColors.primaryDeep,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radius,
                                    ),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.chat_bubble_outline,
                                  color: AppColors.primaryDeep,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSizes.s8),
                            // Tambah ke Keranjang
                            SizedBox(
                              width: 48,
                              height: AppSizes.minTouchTarget,
                              child: OutlinedButton(
                                onPressed: () => _handleAddToCart(product),
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  side: const BorderSide(
                                    color: AppColors.primaryDeep,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radius,
                                    ),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.add_shopping_cart,
                                  color: AppColors.primaryDeep,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSizes.s10),
                            // Tombol Transaksi Utama In-App
                            Expanded(
                              child: AppButton(
                                text: 'Beli Sekarang',
                                icon: Icons.shopping_bag_outlined,
                                onPressed: () => _handleBuyNow(product),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
        loading: () => const LoadingView(message: 'Memuat detail pakaian...'),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () =>
              ref.invalidate(productDetailProvider(widget.productId)),
        ),
      ),
    );
  }
}
