import '../../../core/widgets/loopin_brand.dart';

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
import '../../catalog/models/product.dart';
import '../../order/models/order.dart';
import '../../order/providers/order_provider.dart';
import '../../product/providers/product_provider.dart';

class MyProductsPage extends ConsumerWidget {
  const MyProductsPage({super.key});

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: const Text(AppStrings.deleteProductConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textOnPrimary,
            ),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref
            .read(productControllerProvider.notifier)
            .deleteProduct(productId: product.id, images: product.images);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Produk berhasil dihapus.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menghapus produk: $e'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleToggleSold(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    final newStatus = product.isSold
        ? AppConstants.statusAvailable
        : AppConstants.statusSold;

    try {
      await ref
          .read(productControllerProvider.notifier)
          .updateAvailabilityStatus(
            productId: product.id,
            newStatus: newStatus,
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus == AppConstants.statusSold
                  ? 'Produk ditandai terjual.'
                  : 'Produk dikembalikan tersedia.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah status produk: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authStateProvider).asData?.value;
    if (authUser == null) {
      return Scaffold(
        appBar: LoopinAppBar(title: const Text(AppStrings.myProductsTitle)),
        body: EmptyView(
          message: 'Silakan masuk terlebih dahulu untuk melihat produk Anda.',
          buttonText: AppStrings.loginButton,
          onButtonPressed: () => context.push(AppRoutes.login),
        ),
      );
    }

    final profile = ref.watch(currentUserProfileProvider).asData?.value;
    if (profile?.isAdmin == true) {
      return Scaffold(
        appBar: LoopinAppBar(title: const Text(AppStrings.myProductsTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.s24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.tagAdmin.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    size: 40,
                    color: AppColors.tagAdmin,
                  ),
                ),
                const SizedBox(height: AppSizes.s16),
                const Text(
                  'Panel Produk Administrator',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSizes.s8),
                const Text(
                  'Akun Admin tidak memiliki inventaris jualan pribadi. Silakan buka Admin Console untuk melihat dan memoderasi seluruh produk di platform.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSizes.s24),
                AppButton(
                  text: 'Buka Moderasi Produk',
                  onPressed: () => context.push(AppRoutes.adminProducts),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final myProductsAsync = ref.watch(myProductsProvider);
    final sellerOrders =
        ref.watch(sellerOrdersProvider).asData?.value ?? const <Order>[];
    final orderByProduct = <String, Order>{};
    for (final o in sellerOrders) {
      final pid = o.productId;
      if (pid.isEmpty) continue;
      final existing = orderByProduct[pid];
      if (existing == null || (existing.isCancelled && !o.isCancelled)) {
        orderByProduct[pid] = o;
      }
    }
    final activeFilter = ref.watch(myProductsFilterProvider);

    return Scaffold(
      appBar: LoopinAppBar(
        title: const Text(AppStrings.myProductsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: AppStrings.addProductTitle,
            onPressed: () => context.push(AppRoutes.sell),
          ),
        ],
      ),
      body: ResponsiveContainer(
        child: Column(
          children: [
            // Filter Tabs (Semua, Tersedia, Terjual, Disembunyikan)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.s14,
                vertical: AppSizes.s8,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text(AppStrings.tabAll),
                      selected: activeFilter == 'all',
                      onSelected: (_) => ref
                          .read(myProductsFilterProvider.notifier)
                          .setFilter('all'),
                    ),
                    const SizedBox(width: AppSizes.s8),
                    ChoiceChip(
                      label: const Text(AppStrings.tabAvailable),
                      selected: activeFilter == AppConstants.statusAvailable,
                      onSelected: (_) => ref
                          .read(myProductsFilterProvider.notifier)
                          .setFilter(AppConstants.statusAvailable),
                    ),
                    const SizedBox(width: AppSizes.s8),
                    ChoiceChip(
                      label: const Text(AppStrings.tabSold),
                      selected: activeFilter == AppConstants.statusSold,
                      onSelected: (_) => ref
                          .read(myProductsFilterProvider.notifier)
                          .setFilter(AppConstants.statusSold),
                    ),
                    const SizedBox(width: AppSizes.s8),
                    ChoiceChip(
                      label: const Text(AppStrings.tabHidden),
                      selected: activeFilter == AppConstants.statusHidden,
                      onSelected: (_) => ref
                          .read(myProductsFilterProvider.notifier)
                          .setFilter(AppConstants.statusHidden),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(),

            // Product List
            Expanded(
              child: myProductsAsync.when(
                data: (products) {
                  if (products.isEmpty) {
                    return RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async => ref.invalidate(myProductsProvider),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: MediaQuery.of(context).size.height * 0.5,
                          ),
                          alignment: Alignment.center,
                          child: EmptyView(
                            message: 'Belum ada produk pada kategori ini.',
                            icon: Icons.checkroom_outlined,
                            buttonText: 'Tambah Produk Sekarang',
                            onButtonPressed: () => context.push(AppRoutes.sell),
                          ),
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      ref.invalidate(myProductsProvider);
                      ref.invalidate(sellerOrdersProvider);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.all(AppSizes.s14),
                      itemCount: products.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSizes.s12),
                      itemBuilder: (context, index) {
                        final product = products[index];
                        final imageUrl = product.primaryImageUrl;
                        final linkedOrder = orderByProduct[product.id];
                        final activeOrder =
                            linkedOrder != null && !linkedOrder.isCancelled
                            ? linkedOrder
                            : null;

                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusMd,
                            ),
                            border: Border.all(
                              color: AppColors.border,
                              width: AppSizes.borderThin,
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
                          padding: const EdgeInsets.all(AppSizes.s12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Foto Thumbnail
                                  Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceVariant,
                                      borderRadius: BorderRadius.circular(
                                        AppSizes.radiusSm,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child:
                                        imageUrl != null && imageUrl.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: imageUrl,
                                            fit: BoxFit.cover,
                                            memCacheWidth: 256,
                                            placeholder: (_, _) => const Center(
                                              child: SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              ),
                                            ),
                                            errorWidget: (_, _, _) =>
                                                const Icon(
                                                  Icons.checkroom,
                                                  size: 28,
                                                  color: AppColors.borderMedium,
                                                ),
                                          )
                                        : const Icon(
                                            Icons.checkroom,
                                            size: 28,
                                            color: AppColors.borderMedium,
                                          ),
                                  ),
                                  const SizedBox(width: AppSizes.s12),

                                  // Info Utama
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          CurrencyFormatter.format(
                                            product.price,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          children: [
                                            AppBadge(
                                              code: product.status,
                                              type: AppBadgeType.availability,
                                            ),
                                            AppBadge(
                                              code: product.moderationStatus,
                                              type: AppBadgeType.moderation,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              // Alasan Penolakan/Penangguhan Admin (jika ada)
                              if (product.isRejected) ...[
                                const SizedBox(height: AppSizes.s10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(AppSizes.s10),
                                  decoration: BoxDecoration(
                                    color: AppColors.error.withValues(
                                      alpha: 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusSm,
                                    ),
                                    border: Border.all(
                                      color: AppColors.error.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.warning_amber_rounded,
                                            size: 16,
                                            color: AppColors.error,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Produk Ditolak oleh Admin',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (product.moderationReason != null &&
                                          product
                                              .moderationReason!
                                              .isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'Alasan: ${product.moderationReason}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Silakan perbaiki data produk via tombol Edit agar dapat diajukan kembali ke kurasi.',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else if (product.moderationReason != null &&
                                  product.moderationReason!.isNotEmpty) ...[
                                const SizedBox(height: AppSizes.s10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(AppSizes.s8),
                                  decoration: BoxDecoration(
                                    color: AppColors.notesBg,
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusXs,
                                    ),
                                    border: Border.all(
                                      color: AppColors.notesBorder,
                                    ),
                                  ),
                                  child: Text(
                                    'Catatan Admin: ${product.moderationReason}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.notesText,
                                    ),
                                  ),
                                ),
                              ],

                              if (activeOrder != null) ...[
                                const SizedBox(height: AppSizes.s10),
                                _ProductOrderStatusBanner(order: activeOrder),
                              ],

                              const SizedBox(height: AppSizes.s10),
                              const Divider(),

                              // Aksi Cepat
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (activeOrder == null ||
                                      activeOrder.isCompleted) ...[
                                    TextButton.icon(
                                      icon: const Icon(Icons.edit, size: 16),
                                      label: const Text('Edit'),
                                      onPressed: () => context.push(
                                        '/product/${product.id}/edit',
                                      ),
                                    ),
                                    TextButton.icon(
                                      icon: Icon(
                                        product.isSold
                                            ? Icons.undo
                                            : Icons.check_circle_outline,
                                        size: 16,
                                      ),
                                      label: Text(
                                        product.isSold
                                            ? AppStrings.markAsAvailable
                                            : AppStrings.markAsSold,
                                      ),
                                      onPressed: () => _handleToggleSold(
                                        context,
                                        ref,
                                        product,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: AppColors.error,
                                      ),
                                      tooltip: AppStrings.delete,
                                      onPressed: () =>
                                          _handleDelete(context, ref, product),
                                    ),
                                  ] else
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.receipt_long_outlined,
                                        size: 16,
                                      ),
                                      label: Text(
                                        activeOrder.isWaitingConfirmation
                                            ? 'Verifikasi Pembayaran'
                                            : 'Kelola Pesanan',
                                      ),
                                      onPressed: () => context.push(
                                        activeOrder.isWaitingConfirmation
                                            ? AppRoutes
                                                  .sellerPaymentVerifications
                                            : '/orders/${activeOrder.id}',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () =>
                    const LoadingView(message: 'Memuat produk Anda...'),
                error: (err, _) => ErrorView(
                  message: err.toString(),
                  onRetry: () => ref.invalidate(myProductsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductOrderStatusBanner extends StatelessWidget {
  final Order order;

  const _ProductOrderStatusBanner({required this.order});

  @override
  Widget build(BuildContext context) {
    final (
      Color color,
      IconData icon,
      String title,
      String subtitle,
    ) = switch (order) {
      _ when order.isWaitingConfirmation => (
        AppColors.warning,
        Icons.payments_outlined,
        'Pembayaran Masuk • Perlu Konfirmasi',
        'Pesanan ${order.orderNumber} menunggu verifikasi bukti transfer Anda.',
      ),
      _ when order.isWaitingPayment => (
        AppColors.warning,
        Icons.hourglass_bottom_rounded,
        'Dibeli • Menunggu Pembayaran',
        'Pesanan ${order.orderNumber} dibuat, menunggu pembeli mengunggah bukti bayar.',
      ),
      _ when order.isProcessing => (
        AppColors.success,
        Icons.local_shipping_outlined,
        'Pembayaran Dikonfirmasi • Siap Dikirim',
        'Pesanan ${order.orderNumber} sudah lunas, segera kemas dan unggah resi.',
      ),
      _ when order.isShipped => (
        AppColors.primaryDeep,
        Icons.local_shipping,
        'Sedang Dikirim ke Pembeli',
        'Pesanan ${order.orderNumber} dalam perjalanan menuju pembeli.',
      ),
      _ when order.isCompleted => (
        AppColors.success,
        Icons.verified_outlined,
        'Transaksi Selesai • Terjual',
        'Pesanan ${order.orderNumber} telah diterima dan diselesaikan pembeli.',
      ),
      _ when order.isDisputed => (
        AppColors.error,
        Icons.gavel_outlined,
        'Transaksi Dalam Sengketa',
        'Pesanan ${order.orderNumber} sedang ditinjau oleh admin.',
      ),
      _ => (
        AppColors.textSecondary,
        Icons.receipt_long_outlined,
        'Status Pesanan: ${order.status}',
        'Pesanan ${order.orderNumber}',
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.s10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
