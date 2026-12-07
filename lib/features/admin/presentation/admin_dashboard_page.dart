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
import '../../../core/widgets/state_views.dart';
import '../../catalog/models/product.dart';
import '../../report/models/report.dart';
import '../providers/admin_provider.dart';
import 'widgets/admin_ui_components.dart';

class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardStatsProvider);
    final productsAsync = ref.watch(adminPendingProductsProvider);
    final reportsAsync = ref.watch(adminReportsProvider);

    return RefreshIndicator(
      color: AppColors.tagAdmin,
      onRefresh: () async {
        ref.invalidate(adminDashboardStatsProvider);
        ref.invalidate(adminPendingProductsProvider);
        ref.invalidate(adminReportsProvider);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final isTabletOrWide = constraints.maxWidth >= 640;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.s16),
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header ringkas + tombol refresh
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Metrik Operasional Platform',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        ref.invalidate(adminDashboardStatsProvider);
                        ref.invalidate(adminPendingProductsProvider);
                        ref.invalidate(adminReportsProvider);
                      },
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Muat Ulang'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.tagAdmin,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.s10),

                // KPI Summary Grid (4 kolom di desktop, 2 kolom di mobile)
                statsAsync.when(
                  data: (stats) => GridView.count(
                    crossAxisCount: isWide ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: isWide ? 2.1 : 1.75,
                    children: [
                      _KpiTile(
                        label: AppStrings.statActiveUsers,
                        value: stats.activeUsers,
                        accent: AppColors.tagBuyer,
                        icon: Icons.people_outline,
                        onTap: () => context.go(AppRoutes.adminUsers),
                      ),
                      _KpiTile(
                        label: AppStrings.statPendingProducts,
                        value: stats.pendingProducts,
                        accent: AppColors.modPending,
                        icon: Icons.hourglass_top,
                        onTap: () {
                          ref
                              .read(adminProductFilterProvider.notifier)
                              .setFilter(AppConstants.modPending);
                          context.go(AppRoutes.adminProducts);
                        },
                      ),
                      _KpiTile(
                        label: 'Total Transaksi',
                        value: stats.totalOrders,
                        accent: AppColors.modApproved,
                        icon: Icons.receipt_long_outlined,
                        onTap: () => context.go(AppRoutes.adminOrders),
                      ),
                      _KpiTile(
                        label: 'Laporan & Sengketa',
                        value: stats.pendingReports + stats.openDisputes,
                        accent: AppColors.error,
                        icon: Icons.flag_outlined,
                        onTap: () => context.go(
                          stats.openDisputes > 0
                              ? AppRoutes.adminDisputes
                              : AppRoutes.adminReports,
                        ),
                      ),
                    ],
                  ),
                  loading: () => const AdminPanel(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => ErrorView(
                    message: e.toString(),
                    onRetry: () => ref.invalidate(adminDashboardStatsProvider),
                  ),
                ),

                const SizedBox(height: AppSizes.s20),

                // Panel Operasional: Antrean Produk Pending & Laporan Pending
                if (isTabletOrWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _PendingProductsPanel(
                          productsAsync: productsAsync,
                          onViewAll: () {
                            ref
                                .read(adminProductFilterProvider.notifier)
                                .setFilter(AppConstants.modPending);
                            context.go(AppRoutes.adminProducts);
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _PendingReportsPanel(
                          reportsAsync: reportsAsync,
                          onViewAll: () => context.go(AppRoutes.adminReports),
                        ),
                      ),
                    ],
                  )
                else ...[
                  _PendingProductsPanel(
                    productsAsync: productsAsync,
                    onViewAll: () {
                      ref
                          .read(adminProductFilterProvider.notifier)
                          .setFilter(AppConstants.modPending);
                      context.go(AppRoutes.adminProducts);
                    },
                  ),
                  const SizedBox(height: 16),
                  _PendingReportsPanel(
                    reportsAsync: reportsAsync,
                    onViewAll: () => context.go(AppRoutes.adminReports),
                  ),
                ],
                const SizedBox(height: AppSizes.s24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final int value;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AdminPanel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const Spacer(),
                const Icon(
                  Icons.arrow_forward,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ],
            ),
            Text(
              value.toString(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: accent,
                height: 1.1,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingProductsPanel extends StatelessWidget {
  final AsyncValue<List<Product>> productsAsync;
  final VoidCallback onViewAll;

  const _PendingProductsPanel({
    required this.productsAsync,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: AppColors.modPending,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Antrean Moderasi Produk',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onViewAll,
                  child: const Text('Kelola Semua'),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          productsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Gagal memuat antrean produk: $e',
                style: const TextStyle(color: AppColors.error, fontSize: 13),
              ),
            ),
            data: (products) {
              final pending = products
                  .where((p) => p.moderationStatus == AppConstants.modPending)
                  .take(5)
                  .toList();
              if (pending.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tidak ada produk yang menunggu moderasi.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pending.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.borderLight),
                itemBuilder: (context, index) {
                  final p = pending[index];
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: p.primaryImageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: p.primaryImageUrl!,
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
                    title: Text(
                      p.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${p.sellerName} • ${CurrencyFormatter.format(p.price)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const AdminStatusBadge(
                      label: 'PENDING',
                      color: AppColors.modPending,
                    ),
                    onTap: onViewAll,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PendingReportsPanel extends StatelessWidget {
  final AsyncValue<List<Report>> reportsAsync;
  final VoidCallback onViewAll;

  const _PendingReportsPanel({
    required this.reportsAsync,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.flag_outlined,
                  size: 18,
                  color: AppColors.error,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Laporan Menunggu Tindak Lanjut',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onViewAll,
                  child: const Text('Kelola Semua'),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          reportsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Gagal memuat laporan: $e',
                style: const TextStyle(color: AppColors.error, fontSize: 13),
              ),
            ),
            data: (reports) {
              final pending = reports
                  .where((r) => r.status.toLowerCase() == 'pending')
                  .take(5)
                  .toList();
              if (pending.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tidak ada laporan yang menunggu tindak lanjut.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pending.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.borderLight),
                itemBuilder: (context, index) {
                  final r = pending[index];
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Icon(
                      r.targetType == 'product'
                          ? Icons.checkroom
                          : Icons.person_outline,
                      size: 20,
                      color: AppColors.error,
                    ),
                    title: Text(
                      r.reason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Tipe: ${r.targetType.toUpperCase()} • ${r.description?.isNotEmpty == true ? r.description! : 'Tanpa keterangan'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const AdminStatusBadge(
                      label: 'PENDING',
                      color: AppColors.error,
                    ),
                    onTap: onViewAll,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
