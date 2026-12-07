import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../order/models/order.dart';
import '../../order/models/payment_proof.dart';
import '../../order/providers/order_provider.dart';

final sellerPendingVerificationsProvider =
    FutureProvider.autoDispose<List<Order>>((ref) async {
      return ref
          .watch(orderRepositoryProvider)
          .getSellerPendingPaymentVerifications();
    });

class SellerPaymentVerificationsPage extends ConsumerWidget {
  const SellerPaymentVerificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(sellerPendingVerificationsProvider);

    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Verifikasi Pembayaran')),
      body: ResponsiveContainer(
        child: ordersAsync.when(
          loading: () =>
              const LoadingView(message: 'Memuat antrean verifikasi...'),
          error: (e, _) => ErrorView(
            message: 'Gagal memuat verifikasi pembayaran: $e',
            onRetry: () => ref.invalidate(sellerPendingVerificationsProvider),
          ),
          data: (orders) {
            if (orders.isEmpty) {
              return const EmptyView(
                message: 'Belum ada pembayaran yang menunggu verifikasi.',
              );
            }

            return RefreshIndicator(
              onRefresh: () async =>
                  ref.invalidate(sellerPendingVerificationsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSizes.s16),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _VerificationOrderCard(
                  order: orders[index],
                  onUpdated: () {
                    ref.invalidate(sellerPendingVerificationsProvider);
                    ref.invalidate(sellerOrdersProvider);
                    ref.invalidate(orderDetailProvider(orders[index].id));
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VerificationOrderCard extends ConsumerStatefulWidget {
  final Order order;
  final VoidCallback onUpdated;

  const _VerificationOrderCard({required this.order, required this.onUpdated});

  @override
  ConsumerState<_VerificationOrderCard> createState() =>
      _VerificationOrderCardState();
}

class _VerificationOrderCardState
    extends ConsumerState<_VerificationOrderCard> {
  PaymentProof? _latestProof;
  String? _proofUrl;
  String? _loadError;
  bool _loading = true;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _loadProof();
  }

  @override
  void didUpdateWidget(covariant _VerificationOrderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id ||
        oldWidget.order.updatedAt != widget.order.updatedAt) {
      _loadProof();
    }
  }

  Future<void> _loadProof() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final repo = ref.read(orderRepositoryProvider);
      final proofs = await repo.getPaymentProofs(widget.order.id);
      String? url;
      if (proofs.isNotEmpty) {
        url = await repo.getPaymentProofSignedUrl(proofs.first.proofImagePath);
      }
      if (mounted) {
        setState(() {
          _latestProof = proofs.isNotEmpty ? proofs.first : null;
          _proofUrl = url;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _verify(bool approved) async {
    String? reason;
    if (!approved) {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (dCtx) => AlertDialog(
          title: const Text('Tolak Bukti Pembayaran'),
          content: TextField(
            controller: ctrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alasan Penolakan *',
              hintText: 'Contoh: Dana belum masuk / nominal tidak sesuai',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (ctrl.text.trim().isEmpty) return;
                Navigator.pop(dCtx, true);
              },
              child: const Text('Tolak Bukti'),
            ),
          ],
        ),
      );
      reason = ctrl.text.trim();
      ctrl.dispose();
      if (ok != true || reason.isEmpty) return;
    }

    setState(() => _processing = true);
    try {
      await ref
          .read(orderRepositoryProvider)
          .sellerVerifyPayment(
            orderId: widget.order.id,
            approved: approved,
            reason: reason,
          );
      widget.onUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approved
                  ? 'Pembayaran dikonfirmasi. Pesanan siap diproses.'
                  : 'Bukti pembayaran ditolak dan pembeli diberi notifikasi.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memproses verifikasi: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final methodName =
        (o.paymentMethodSnapshot?['method_name'] as String?) ?? o.paymentMethod;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  o.orderNumber,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
              ),
              AppBadge(code: o.status, type: AppBadgeType.order),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            o.productTitle,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Tagihan: ${CurrencyFormatter.format(o.totalAmount)} • Metode: $methodName',
            style: const TextStyle(
              color: AppColors.primaryDeep,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
          if (o.recipientName != null) ...[
            const SizedBox(height: 4),
            Text(
              'Pembeli: ${o.recipientName}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (_loading)
            const LinearProgressIndicator()
          else if (_latestProof != null) ...[
            if (_proofUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _proofUrl!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Nominal dikirim: ${CurrencyFormatter.format(_latestProof!.paidAmount)} • Waktu: ${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(_latestProof!.paidAt)}',
              style: const TextStyle(fontSize: 12.5),
            ),
            if (_latestProof!.notes != null &&
                _latestProof!.notes!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Catatan pembeli: ${_latestProof!.notes}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ] else if (_loadError != null)
            Text(
              'Gagal memuat bukti pembayaran: $_loadError',
              style: const TextStyle(color: AppColors.error, fontSize: 12.5),
            )
          else
            const Text(
              'Bukti pembayaran belum tersedia.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  text: 'Tolak Bukti',
                  variant: AppButtonVariant.outline,
                  isLoading: _processing,
                  onPressed: _processing ? null : () => _verify(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  text: 'Konfirmasi Lunas',
                  isLoading: _processing,
                  onPressed: _processing ? null : () => _verify(true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.push('/orders/${o.id}'),
              child: const Text('Lihat Detail Pesanan'),
            ),
          ),
        ],
      ),
    );
  }
}
