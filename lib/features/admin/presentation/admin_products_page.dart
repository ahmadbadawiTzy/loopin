import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../catalog/models/product.dart';
import '../providers/admin_provider.dart';
import 'widgets/admin_ui_components.dart';

class AdminProductsPage extends ConsumerStatefulWidget {
  const AdminProductsPage({super.key});

  @override
  ConsumerState<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends ConsumerState<AdminProductsPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _promptAction({
    required BuildContext context,
    required Product product,
    required String targetStatus,
    required String actionLabel,
    required Color color,
    bool requiresReason = false,
  }) async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$actionLabel Produk'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Anda akan mengubah status produk "${product.title}" menjadi $targetStatus.',
                style: const TextStyle(fontSize: 13),
              ),
              if (requiresReason) ...[
                const SizedBox(height: AppSizes.s12),
                TextFormField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Alasan Tindakan (Wajib)',
                    hintText: 'Contoh: Foto tidak jelas, barang terlarang...',
                  ),
                  maxLines: 2,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Alasan wajib diisi.';
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (requiresReason && !formKey.currentState!.validate()) {
                return;
              }
              Navigator.of(context).pop(true);
            },
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    final reason = reasonController.text.trim();
    Future.delayed(const Duration(milliseconds: 350), reasonController.dispose);

    if (confirmed == true) {
      final adminUser = ref.read(authStateProvider).asData?.value;
      if (adminUser == null) return;

      await ref
          .read(adminControllerProvider.notifier)
          .moderateProduct(
            productId: product.id,
            newStatus: targetStatus,
            reason: reason.isEmpty ? null : reason,
            adminId: adminUser.uid,
          );

      final actionState = ref.read(adminControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              actionState.hasError
                  ? actionState.error.toString()
                  : 'Status produk berhasil diubah ke $targetStatus.',
            ),
            backgroundColor: actionState.hasError
                ? AppColors.error
                : AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<Product> _filterProducts(List<Product> products) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return products;
    return products.where((p) {
      final title = p.title.toLowerCase();
      final seller = p.sellerName.toLowerCase();
      final city = (p.sellerCity ?? '').toLowerCase();
      final category = p.categoryName.toLowerCase();
      return title.contains(q) ||
          seller.contains(q) ||
          city.contains(q) ||
          category.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(adminProductsProvider);
    final activeFilter = ref.watch(adminProductFilterProvider);

    return Column(
      children: [
        AdminFilterToolbar(
          searchController: _searchController,
          searchHint: 'Cari judul produk, penjual, kota, atau kategori...',
          onSearchChanged: (val) => setState(() => _searchQuery = val),
          onRefresh: () => ref.invalidate(adminProductsProvider),
          filters: [
            AdminFilterChip(
              label: 'Pending',
              selected: activeFilter == AppConstants.modPending,
              onSelected: () => ref
                  .read(adminProductFilterProvider.notifier)
                  .setFilter(AppConstants.modPending),
            ),
            AdminFilterChip(
              label: 'Disetujui',
              selected: activeFilter == AppConstants.modApproved,
              onSelected: () => ref
                  .read(adminProductFilterProvider.notifier)
                  .setFilter(AppConstants.modApproved),
            ),
            AdminFilterChip(
              label: 'Ditolak',
              selected: activeFilter == AppConstants.modRejected,
              onSelected: () => ref
                  .read(adminProductFilterProvider.notifier)
                  .setFilter(AppConstants.modRejected),
            ),
            AdminFilterChip(
              label: 'Ditangguhkan',
              selected: activeFilter == AppConstants.modSuspended,
              onSelected: () => ref
                  .read(adminProductFilterProvider.notifier)
                  .setFilter(AppConstants.modSuspended),
            ),
            AdminFilterChip(
              label: 'Semua',
              selected: activeFilter == 'all',
              onSelected: () => ref
                  .read(adminProductFilterProvider.notifier)
                  .setFilter('all'),
            ),
          ],
        ),
        Expanded(
          child: productsAsync.when(
            data: (products) {
              final filtered = _filterProducts(products);
              if (filtered.isEmpty) {
                return const EmptyView(
                  message: 'Tidak ada produk yang cocok dengan filter ini.',
                  icon: Icons.inventory_2_outlined,
                );
              }

              return RefreshIndicator(
                color: AppColors.tagAdmin,
                onRefresh: () async => ref.invalidate(adminProductsProvider),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 780) {
                      return _buildDesktopTable(context, filtered);
                    }
                    return _buildMobileList(context, filtered);
                  },
                ),
              );
            },
            loading: () =>
                const LoadingView(message: 'Memuat daftar produk...'),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(adminProductsProvider),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopTable(BuildContext context, List<Product> products) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      child: AdminPanel(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowHeight: 44,
                dataRowMinHeight: 60,
                dataRowMaxHeight: 72,
                columnSpacing: 20,
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF7F8FA),
                ),
                columns: const [
                  DataColumn(
                    label: Text(
                      'Produk',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Kategori',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Penjual',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Harga',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Moderasi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Aksi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
                rows: products.map((product) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: product.primaryImageUrl != null
                                    ? CachedNetworkImage(
                                        imageUrl: product.primaryImageUrl!,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        color: AppColors.borderLight,
                                        child: const Icon(
                                          Icons.checkroom,
                                          size: 18,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 210,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (product.moderationReason != null &&
                                      product.moderationReason!.isNotEmpty)
                                    Text(
                                      product.moderationReason!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.error,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Text(
                          product.categoryName.isNotEmpty
                              ? product.categoryName
                              : '-',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      DataCell(
                        Text(
                          product.sellerName.isNotEmpty
                              ? product.sellerName
                              : 'Anonim',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      DataCell(
                        Text(
                          CurrencyFormatter.format(product.price),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(
                        AppBadge(
                          code: product.moderationStatus,
                          type: AppBadgeType.moderation,
                        ),
                      ),
                      DataCell(_buildActionButtons(context, product)),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList(BuildContext context, List<Product> products) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: products.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final product = products[index];
        return AdminPanel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: product.primaryImageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: product.primaryImageUrl!,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: AppColors.borderLight,
                              child: const Icon(
                                Icons.checkroom,
                                color: AppColors.textMuted,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                product.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            AppBadge(
                              code: product.moderationStatus,
                              type: AppBadgeType.moderation,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${CurrencyFormatter.format(product.price)} • ${product.categoryName.isNotEmpty ? product.categoryName : '-'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Penjual: ${product.sellerName.isNotEmpty ? product.sellerName : 'Anonim'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (product.moderationReason != null &&
                  product.moderationReason!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Catatan: ${product.moderationReason}',
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ],
              const Divider(height: 16, color: AppColors.borderLight),
              _buildActionButtons(context, product),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionButtons(BuildContext context, Product product) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        OutlinedButton(
          onPressed: () => context.push('/product/${product.id}'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            side: const BorderSide(color: AppColors.border),
            foregroundColor: AppColors.textPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: const Text('Detail', style: TextStyle(fontSize: 12)),
        ),
        if (product.moderationStatus != AppConstants.modApproved)
          FilledButton(
            onPressed: () => _promptAction(
              context: context,
              product: product,
              targetStatus: AppConstants.modApproved,
              actionLabel: 'Setujui',
              color: AppColors.modApproved,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.modApproved,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Setujui', style: TextStyle(fontSize: 12)),
          ),
        if (product.moderationStatus == AppConstants.modPending)
          FilledButton(
            onPressed: () => _promptAction(
              context: context,
              product: product,
              targetStatus: AppConstants.modRejected,
              actionLabel: 'Tolak',
              color: AppColors.modRejected,
              requiresReason: true,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.modRejected,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Tolak', style: TextStyle(fontSize: 12)),
          ),
        if (product.moderationStatus == AppConstants.modApproved)
          FilledButton(
            onPressed: () => _promptAction(
              context: context,
              product: product,
              targetStatus: AppConstants.modSuspended,
              actionLabel: 'Tangguhkan',
              color: AppColors.modSuspended,
              requiresReason: true,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.modSuspended,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Tangguhkan', style: TextStyle(fontSize: 12)),
          ),
      ],
    );
  }
}
