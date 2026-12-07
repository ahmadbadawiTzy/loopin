import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/state_views.dart';
import '../../order/models/order.dart';
import '../providers/admin_provider.dart';
import 'widgets/admin_ui_components.dart';

class AdminOrdersPage extends ConsumerStatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  ConsumerState<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends ConsumerState<AdminOrdersPage> {
  final _searchController = TextEditingController();
  String _query = '';
  String _statusFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesStatus(Order o, String filter) {
    switch (filter) {
      case 'all':
        return true;
      case AppConstants.orderWaitingPayment:
        return o.isWaitingPayment;
      case AppConstants.orderWaitingConfirmation:
        return o.isWaitingConfirmation;
      case AppConstants.orderProcessing:
        return o.isProcessing;
      case AppConstants.orderShipped:
        return o.isShipped;
      case AppConstants.orderCompleted:
        return o.isCompleted;
      case AppConstants.orderCancelled:
        return o.isCancelled;
      case AppConstants.orderDisputed:
        return o.isDisputed;
      default:
        return o.status == filter;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(adminOrdersProvider);

    return Column(
      children: [
        AdminFilterToolbar(
          searchController: _searchController,
          searchHint: 'Cari nomor pesanan atau nama produk...',
          onSearchChanged: (v) => setState(() => _query = v),
          onRefresh: () => ref.invalidate(adminOrdersProvider),
          filters: [
            AdminFilterChip(
              label: 'Semua',
              selected: _statusFilter == 'all',
              onSelected: () => setState(() => _statusFilter = 'all'),
            ),
            AdminFilterChip(
              label: 'Menunggu Bayar',
              selected: _statusFilter == AppConstants.orderWaitingPayment,
              onSelected: () => setState(
                () => _statusFilter = AppConstants.orderWaitingPayment,
              ),
            ),
            AdminFilterChip(
              label: 'Konfirmasi',
              selected: _statusFilter == AppConstants.orderWaitingConfirmation,
              onSelected: () => setState(
                () => _statusFilter = AppConstants.orderWaitingConfirmation,
              ),
            ),
            AdminFilterChip(
              label: 'Diproses',
              selected: _statusFilter == AppConstants.orderProcessing,
              onSelected: () =>
                  setState(() => _statusFilter = AppConstants.orderProcessing),
            ),
            AdminFilterChip(
              label: 'Dikirim',
              selected: _statusFilter == AppConstants.orderShipped,
              onSelected: () =>
                  setState(() => _statusFilter = AppConstants.orderShipped),
            ),
            AdminFilterChip(
              label: 'Selesai',
              selected: _statusFilter == AppConstants.orderCompleted,
              onSelected: () =>
                  setState(() => _statusFilter = AppConstants.orderCompleted),
            ),
            AdminFilterChip(
              label: 'Dibatalkan',
              selected: _statusFilter == AppConstants.orderCancelled,
              onSelected: () =>
                  setState(() => _statusFilter = AppConstants.orderCancelled),
            ),
            AdminFilterChip(
              label: 'Bermasalah',
              selected: _statusFilter == AppConstants.orderDisputed,
              onSelected: () =>
                  setState(() => _statusFilter = AppConstants.orderDisputed),
            ),
          ],
        ),
        Expanded(
          child: ordersAsync.when(
            loading: () =>
                const LoadingView(message: 'Memuat seluruh transaksi...'),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(adminOrdersProvider),
            ),
            data: (orders) {
              final q = _query.trim().toLowerCase();
              final filtered = orders.where((o) {
                if (!_matchesStatus(o, _statusFilter)) {
                  return false;
                }
                if (q.isEmpty) return true;
                return o.orderNumber.toLowerCase().contains(q) ||
                    o.productTitle.toLowerCase().contains(q);
              }).toList();

              if (filtered.isEmpty) {
                return const EmptyView(
                  message: 'Tidak ada transaksi ditemukan.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final o = filtered[idx];
                  return AdminPanel(
                    child: ListTile(
                      title: Text(
                        '${o.orderNumber} • ${o.productTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        'Total: ${CurrencyFormatter.format(o.totalAmount)} • Kurir: ${o.courier ?? '-'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: AppBadge(
                        code: o.status,
                        type: AppBadgeType.order,
                      ),
                      onTap: () => context.push('/orders/${o.id}'),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
