import '../../../core/widgets/loopin_brand.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/state_views.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';

class MyOrdersPage extends ConsumerStatefulWidget {
  final bool isSellerView;
  final int initialTabIndex;

  const MyOrdersPage({
    super.key,
    this.isSellerView = false,
    this.initialTabIndex = 0,
  });

  @override
  ConsumerState<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends ConsumerState<MyOrdersPage>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    if (!widget.isSellerView) {
      _tabController = TabController(
        length: 3,
        vsync: this,
        initialIndex: widget.initialTabIndex.clamp(0, 2),
      );
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    if (widget.isSellerView) {
      return Scaffold(
        backgroundColor: AppColors.surfaceVariant,
        appBar: LoopinAppBar(
          title: const Text(
            'Pesanan Masuk',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          backgroundColor: AppColors.surface,
          elevation: 0,
          centerTitle: true,
          leading: canPop
              ? IconButton(
                  icon: const Icon(
                    Icons.arrow_back,
                    color: AppColors.textPrimary,
                  ),
                  onPressed: () => context.pop(),
                )
              : null,
        ),
        body: _OrderListView(
          type: OrderViewType.seller,
          emptyTitle: 'Belum Ada Pesanan Masuk',
          emptyMessage:
              'Pesanan pakaian dari calon pembeli akan muncul di sini.',
          emptyIcon: Icons.storefront_outlined,
          onRefresh: () async => ref.invalidate(sellerOrdersProvider),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      appBar: LoopinAppBar(
        title: const Text(
          'Pesanan Saya',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: true,
        leading: canPop
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back,
                  color: AppColors.textPrimary,
                ),
                onPressed: () => context.pop(),
              )
            : null,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 13.5,
          ),
          tabs: const [
            Tab(text: 'Berlangsung'),
            Tab(text: 'Selesai'),
            Tab(text: 'Dibatalkan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _OrderListView(
            type: OrderViewType.buyer,
            filterGroup: _CustomerOrderGroup.ongoing,
            emptyTitle: 'Belum Ada Pesanan Berlangsung',
            emptyMessage: 'Yuk jelajahi pakaian preloved impianmu di Loopin!',
            emptyIcon: Icons.shopping_bag_outlined,
            onRefresh: () async => ref.invalidate(buyerOrdersProvider),
          ),
          _OrderListView(
            type: OrderViewType.buyer,
            filterGroup: _CustomerOrderGroup.completed,
            emptyTitle: 'Belum Ada Pesanan Selesai',
            emptyMessage:
                'Pesanan yang sudah kamu terima akan tampil di tab ini.',
            emptyIcon: Icons.check_circle_outline,
            onRefresh: () async => ref.invalidate(buyerOrdersProvider),
          ),
          _OrderListView(
            type: OrderViewType.buyer,
            filterGroup: _CustomerOrderGroup.cancelled,
            emptyTitle: 'Tidak Ada Pesanan Dibatalkan',
            emptyMessage: 'Pesanan yang dibatalkan akan tampil di sini.',
            emptyIcon: Icons.cancel_outlined,
            onRefresh: () async => ref.invalidate(buyerOrdersProvider),
          ),
        ],
      ),
    );
  }
}

enum OrderViewType { buyer, seller }

enum _CustomerOrderGroup { all, ongoing, completed, cancelled }

class _OrderListView extends ConsumerWidget {
  final OrderViewType type;
  final _CustomerOrderGroup filterGroup;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final Future<void> Function() onRefresh;

  const _OrderListView({
    required this.type,
    this.filterGroup = _CustomerOrderGroup.all,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.onRefresh,
  });

  bool _matchesGroup(Order o) {
    switch (filterGroup) {
      case _CustomerOrderGroup.all:
        return true;
      case _CustomerOrderGroup.ongoing:
        return o.isWaitingPayment ||
            o.isWaitingConfirmation ||
            o.isProcessing ||
            o.isShipped ||
            o.isDisputed;
      case _CustomerOrderGroup.completed:
        return o.isCompleted;
      case _CustomerOrderGroup.cancelled:
        return o.isCancelled;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Order>> ordersAsync = type == OrderViewType.buyer
        ? ref.watch(buyerOrdersProvider)
        : ref.watch(sellerOrdersProvider);

    return ordersAsync.when(
      data: (List<Order> rawOrders) {
        final orders = rawOrders.where(_matchesGroup).toList();
        if (orders.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.55,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.s24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSizes.s20),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              emptyIcon,
                              size: 48,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: AppSizes.s16),
                          Text(
                            emptyTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSizes.s8),
                          Text(
                            emptyMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: onRefresh,
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSizes.s16),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSizes.s12),
            itemBuilder: (context, index) {
              final order = orders[index];
              return _OrderCard(order: order);
            },
          ),
        );
      },
      loading: () => const LoadingView(message: 'Memuat pesanan...'),
      error: (Object err, StackTrace? _) =>
          ErrorView(message: err.toString(), onRetry: onRefresh),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/orders/${order.id}'),
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: Container(
        padding: const EdgeInsets.all(AppSizes.s14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radius),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order number & status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSizes.s6),
                    Text(
                      order.orderNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                AppBadge(code: order.status, type: AppBadgeType.order),
              ],
            ),
            const SizedBox(height: AppSizes.s12),
            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: AppSizes.s12),

            // Product snapshot
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  child:
                      order.productImageUrl != null &&
                          order.productImageUrl!.isNotEmpty
                      ? Image.network(
                          order.productImageUrl!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 56,
                            height: 56,
                            color: AppColors.primaryLight,
                            child: const Icon(
                              Icons.checkroom,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                        )
                      : Container(
                          width: 56,
                          height: 56,
                          color: AppColors.primaryLight,
                          child: const Icon(
                            Icons.checkroom,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ),
                ),
                const SizedBox(width: AppSizes.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.productTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${order.quantity} barang',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.format(order.totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
