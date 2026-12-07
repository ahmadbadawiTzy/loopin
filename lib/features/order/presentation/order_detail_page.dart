import '../../../core/widgets/loopin_brand.dart';

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/order_repository.dart';
import '../models/order.dart';
import '../models/payment_proof.dart';
import '../providers/order_provider.dart';

class OrderDetailPage extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<OrderDetailPage> {
  bool _isProcessingAction = false;

  Future<void> _showReasonDialog({
    required String title,
    required String hintText,
    required String confirmText,
    required ValueChanged<String> onConfirm,
  }) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                label: 'Alasan',
                controller: controller,
                hint: hintText,
                maxLines: 3,
                validator: (val) {
                  if (val == null || val.trim().length < 5) {
                    return 'Alasan minimal 5 karakter';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final text = controller.text.trim();
                Navigator.of(ctx).pop();
                onConfirm(text);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
            ),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(milliseconds: 350), controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));
    final currentUserId = ref.watch(authStateProvider).asData?.value?.id;

    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      appBar: LoopinAppBar(
        title: const Text(
          'Detail Transaksi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return const ErrorView(message: 'Pesanan tidak ditemukan.');
          }

          final isBuyer = currentUserId == order.buyerId;
          final isSeller = currentUserId == order.sellerId;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(orderDetailProvider(widget.orderId));
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSizes.s16),
              children: [
                // Order Number & Status Card
                Container(
                  padding: const EdgeInsets.all(AppSizes.s16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radius),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Nomor Pesanan',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                order.orderNumber,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          AppBadge(
                            code: order.status,
                            type: AppBadgeType.order,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.s12),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSizes.s6),
                          Text(
                            'Dibuat pada ${_formatDateTime(order.createdAt)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.s16),

                // Rejection Notice if applicable
                if (order.rejectionReason != null &&
                    order.rejectionReason!.trim().isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSizes.s16),
                    padding: const EdgeInsets.all(AppSizes.s14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      border: Border.all(color: const Color(0xFFF8B4B4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.cancel_outlined,
                          color: Color(0xFFC81E1E),
                          size: 20,
                        ),
                        const SizedBox(width: AppSizes.s10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Catatan Penolakan',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF9B1C1C),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                order.rejectionReason!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFC81E1E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                if (order.isCancelled)
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSizes.s16),
                    padding: const EdgeInsets.all(AppSizes.s14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      border: Border.all(color: const Color(0xFFD1D5DB)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.highlight_off_rounded,
                          color: Color(0xFF4B5563),
                          size: 20,
                        ),
                        const SizedBox(width: AppSizes.s10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pesanan Dibatalkan',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                order.cancellationReason ??
                                    'Pesanan telah dibatalkan.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Product Card
                Container(
                  padding: const EdgeInsets.all(AppSizes.s16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radius),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pakaian Preloved',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSizes.s12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusSm,
                            ),
                            child:
                                order.productImageUrl != null &&
                                    order.productImageUrl!.isNotEmpty
                                ? Image.network(
                                    order.productImageUrl!,
                                    width: 70,
                                    height: 70,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      width: 70,
                                      height: 70,
                                      color: AppColors.primaryLight,
                                      child: const Icon(
                                        Icons.checkroom,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  )
                                : Container(
                                    width: 70,
                                    height: 70,
                                    color: AppColors.primaryLight,
                                    child: const Icon(
                                      Icons.checkroom,
                                      color: AppColors.primary,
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
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Jumlah: ${order.quantity} pcs',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  CurrencyFormatter.format(order.productPrice),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.s16),
                      const Divider(color: AppColors.borderLight, height: 1),
                      const SizedBox(height: AppSizes.s12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Kesepakatan',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(order.totalAmount),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.s16),

                // Delivery & Notes
                Container(
                  padding: const EdgeInsets.all(AppSizes.s16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radius),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rincian Pengiriman & Janjian',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSizes.s12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSizes.s8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Alamat / Lokasi Serah Terima',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  order.shippingAddress,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (order.notes != null && order.notes!.isNotEmpty) ...[
                        const SizedBox(height: AppSizes.s12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.edit_note_outlined,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: AppSizes.s8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Catatan Pesanan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    order.notes!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSizes.s12),
                      Container(
                        padding: const EdgeInsets.all(AppSizes.s10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusSm,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.payments_outlined,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppSizes.s8),
                            Expanded(
                              child: Text(
                                'Pembayaran: ${order.paymentMethodSnapshot?['method_name'] ?? order.paymentMethod}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.s20),

                // Action Buttons based on Role & Status
                if (!_isProcessingAction) ...[
                  // 1. BUYER ACTIONS (Simplified Flow + Legacy Compatibility)
                  if (isBuyer) ...[
                    if (order.isWaitingPayment) ...[
                      AppButton(
                        text: order.rejectionReason != null
                            ? 'Unggah Ulang Bukti Pembayaran'
                            : 'Bayar & Unggah Bukti',
                        icon: Icons.payments_outlined,
                        onPressed: () async {
                          try {
                            final pay = await ref
                                .read(orderRepositoryProvider)
                                .getPaymentByOrderId(order.id);
                            if (pay != null && context.mounted) {
                              await context.push(
                                '/payment/${pay['external_reference']}',
                              );
                            } else if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Data tagihan pembayaran belum tersedia.',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Gagal membuka halaman pembayaran: $e',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),
                      const SizedBox(height: AppSizes.s10),
                      AppButton(
                        text: 'Batalkan Pesanan',
                        variant: AppButtonVariant.outline,
                        icon: Icons.cancel_outlined,
                        onPressed: () {
                          _showReasonDialog(
                            title: 'Batalkan Pesanan',
                            hintText: 'Tuliskan alasan pembatalan...',
                            confirmText: 'Ya, Batalkan',
                            onConfirm: (reason) {
                              _runC2cAction(
                                () => ref
                                    .read(orderRepositoryProvider)
                                    .cancelPendingOrder(
                                      order.id,
                                      reason: reason,
                                    ),
                                'Pesanan dibatalkan dan stok produk dikembalikan.',
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: AppSizes.s10),
                    ],
                    if (order.isShipped) ...[
                      AppButton(
                        text: 'Konfirmasi Barang Diterima',
                        icon: Icons.check_circle_outline,
                        onPressed: () => _runC2cAction(
                          () => ref
                              .read(orderRepositoryProvider)
                              .buyerConfirmDelivery(order.id),
                          'Transaksi selesai! Terima kasih telah berbelanja.',
                        ),
                      ),
                      const SizedBox(height: AppSizes.s10),
                    ],
                    if (order.isProcessing || order.isShipped)
                      AppButton(
                        text: 'Laporkan Masalah',
                        variant: AppButtonVariant.outline,
                        icon: Icons.report_problem_outlined,
                        onPressed: () => _showDisputeDialog(order),
                      ),
                  ],

                  // 2. SELLER ACTIONS (Simplified Flow)
                  if (isSeller) ...[
                    if (order.isWaitingConfirmation) ...[
                      AppButton(
                        text: 'Periksa & Konfirmasi Pembayaran',
                        icon: Icons.fact_check_outlined,
                        onPressed: () =>
                            context.push('/seller/payment-verifications'),
                      ),
                      const SizedBox(height: AppSizes.s10),
                    ],
                    if (order.isProcessing) ...[
                      AppButton(
                        text: 'Kemas, Isi Resi & Kirim Barang',
                        icon: Icons.local_shipping_outlined,
                        onPressed: () =>
                            context.push('/seller/orders/${order.id}/ship'),
                      ),
                    ],
                  ],
                ] else
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.s16),
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),

                const SizedBox(height: AppSizes.s16),
                _OrderC2cDetailsSection(orderId: order.id, isSeller: isSeller),
                const SizedBox(height: AppSizes.s16),

                // Komunikasi Internal Aplikasi (hanya untuk pembeli/penjual)
                if (isBuyer || isSeller)
                  OutlinedButton.icon(
                    onPressed: () => context.push('/chat'),
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      color: AppColors.primaryDeep,
                    ),
                    label: const Text(
                      'Buka Percakapan (Chat)',
                      style: TextStyle(
                        color: AppColors.primaryDeep,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: AppColors.primaryDeep,
                        width: 1.5,
                      ),
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radius),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSizes.s24),
              ],
            ),
          );
        },
        loading: () => const LoadingView(message: 'Memuat detail pesanan...'),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(orderDetailProvider(widget.orderId)),
        ),
      ),
    );
  }

  Future<void> _runC2cAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    setState(() => _isProcessingAction = true);
    try {
      await action();
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(buyerOrdersProvider);
      ref.invalidate(sellerOrdersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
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
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Future<void> _showDisputeDialog(Order order) async {
    final descController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final picker = ImagePicker();
    String category = 'Barang berbeda dari deskripsi';
    File? evidenceFile;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Ajukan Komplain / Sengketa'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Masalah',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Barang berbeda dari deskripsi',
                        child: Text('Barang berbeda dari deskripsi'),
                      ),
                      DropdownMenuItem(
                        value: 'Barang rusak',
                        child: Text('Barang rusak / cacat'),
                      ),
                      DropdownMenuItem(
                        value: 'Barang tidak sampai',
                        child: Text('Barang tidak sampai'),
                      ),
                      DropdownMenuItem(
                        value: 'Barang tidak sesuai pesanan',
                        child: Text('Barang tidak sesuai pesanan'),
                      ),
                    ],
                    onChanged: (v) => setDialogState(
                      () => category = v ?? 'Barang berbeda dari deskripsi',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Masalah',
                      hintText: 'Jelaskan kendala secara detail...',
                    ),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Jelaskan kendala minimal 5 karakter.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1400,
                        imageQuality: 82,
                      );
                      if (picked != null) {
                        setDialogState(() => evidenceFile = File(picked.path));
                      }
                    },
                    icon: Icon(
                      evidenceFile != null
                          ? Icons.check_circle
                          : Icons.add_a_photo_outlined,
                    ),
                    label: Text(
                      evidenceFile != null
                          ? 'Foto Bukti Terpilih'
                          : 'Lampirkan Foto Bukti (Opsional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(ctx, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Kirim Komplain'),
            ),
          ],
        ),
      ),
    );

    final description = descController.text.trim();
    Future.delayed(const Duration(milliseconds: 350), descController.dispose);

    if (confirmed == true) {
      await _runC2cAction(() async {
        final repo = ref.read(orderRepositoryProvider);
        final paths = <String>[];
        if (evidenceFile != null) {
          final path = await repo.uploadEvidenceFile(
            orderId: order.id,
            file: evidenceFile!,
            prefix: 'dispute',
          );
          paths.add(path);
        }
        await repo.buyerOpenDispute(
          orderId: order.id,
          category: category,
          description: description,
          evidencePaths: paths,
        );
      }, 'Komplain dikirim. Tim admin akan meninjau bukti transaksi ini.');
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _OrderC2cDetailsSection extends ConsumerWidget {
  final String orderId;
  final bool isSeller;

  const _OrderC2cDetailsSection({required this.orderId, this.isSeller = false});

  Future<void> _showManualRefundDialog(
    BuildContext context,
    WidgetRef ref,
    String disputeId,
  ) async {
    final noteController = TextEditingController();
    final picker = ImagePicker();
    File? proofFile;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Catat Bukti Pengembalian Dana'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Unggah bukti transfer pengembalian dana manual ke pembeli.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1400,
                      imageQuality: 85,
                    );
                    if (picked != null) {
                      setDialogState(() => proofFile = File(picked.path));
                    }
                  },
                  icon: Icon(
                    proofFile != null
                        ? Icons.check_circle
                        : Icons.upload_file_outlined,
                  ),
                  label: Text(
                    proofFile != null
                        ? 'Bukti Transfer Terpilih'
                        : 'Pilih Foto Bukti Transfer (Wajib)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Transfer (Opsional)',
                    hintText: 'Misal: Transfer balik ke BCA pembeli',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: proofFile == null
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Simpan Bukti'),
            ),
          ],
        ),
      ),
    );

    final note = noteController.text.trim();
    noteController.dispose();

    if (confirmed == true && proofFile != null) {
      try {
        final repo = ref.read(orderRepositoryProvider);
        final path = await repo.uploadEvidenceFile(
          orderId: orderId,
          file: proofFile!,
          prefix: 'manual_refund',
        );
        await repo.recordManualRefundConfirmation(
          disputeId: disputeId,
          proofPath: path,
          note: note.isEmpty ? null : note,
        );
        ref.invalidate(orderDetailProvider(orderId));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bukti pengembalian dana manual berhasil dicatat.'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString()),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(orderRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder<List<PaymentProof>>(
          future: repo.getPaymentProofs(orderId),
          builder: (context, snap) {
            final proofs = snap.data ?? const <PaymentProof>[];
            if (proofs.isEmpty) return const SizedBox.shrink();
            final latest = proofs.first;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radius),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bukti Pembayaran (${latest.status.toUpperCase()})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Nominal: ${CurrencyFormatter.format(latest.paidAmount)}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  if (latest.notes != null && latest.notes!.isNotEmpty)
                    Text(
                      'Catatan: ${latest.notes}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 8),
                  FutureBuilder<String?>(
                    future: repo.getPaymentProofSignedUrl(
                      latest.proofImagePath,
                    ),
                    builder: (context, urlSnap) {
                      final url = urlSnap.data;
                      if (url == null) return const SizedBox.shrink();
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: url,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
        FutureBuilder<OrderShipmentInfo?>(
          future: repo.getOrderShipment(orderId),
          builder: (context, snap) {
            final ship = snap.data;
            if (ship == null) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radius),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pengiriman & Bukti Pengemasan',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Text('Ekspedisi: ${ship.courier}'),
                  if (ship.trackingNumber != null)
                    Text(
                      'No. Resi: ${ship.trackingNumber}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  if (ship.evidenceItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ship.evidenceItems
                          .where((e) => e.signedUrl != null)
                          .map(
                            (e) => Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: CachedNetworkImage(
                                    imageUrl: e.signedUrl!,
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  e.evidenceType,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        FutureBuilder<OrderDisputeInfo?>(
          future: repo.getOrderDispute(orderId),
          builder: (context, snap) {
            final dispute = snap.data;
            if (dispute == null) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(AppSizes.radius),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sengketa: ${dispute.category} (${dispute.status.toUpperCase()})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(dispute.description),
                  if (dispute.evidenceSignedUrls.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: dispute.evidenceSignedUrls
                          .map(
                            (url) => ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: CachedNetworkImage(
                                imageUrl: url,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (dispute.adminDecision != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Keputusan Admin: ${dispute.adminDecision}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                  if (dispute.needsManualRefund) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Status Pengembalian Dana Manual: Menunggu bukti transfer dari penjual.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.warning,
                      ),
                    ),
                    if (isSeller) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _showManualRefundDialog(context, ref, dispute.id),
                        icon: const Icon(Icons.upload_file_outlined, size: 16),
                        label: const Text('Catat Bukti Pengembalian Dana'),
                      ),
                    ],
                  ],
                  if (dispute.isManualRefundConfirmed) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Pengembalian Dana Manual Terkonfirmasi',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                    if (dispute.manualRefundNote != null &&
                        dispute.manualRefundNote!.isNotEmpty)
                      Text(
                        'Catatan: ${dispute.manualRefundNote}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    if (dispute.manualRefundProofSignedUrl != null) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: dispute.manualRefundProofSignedUrl!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            );
          },
        ),
        FutureBuilder<List<OrderTimelineEvent>>(
          future: repo.getOrderTimeline(orderId),
          builder: (context, snap) {
            final events = snap.data ?? const [];
            if (events.isEmpty) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radius),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Timeline Aktivitas',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  ...events.map(
                    (ev) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 8,
                            color: AppColors.primaryDeep,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ev.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                  ),
                                ),
                                if (ev.description != null)
                                  Text(
                                    ev.description!,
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
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
