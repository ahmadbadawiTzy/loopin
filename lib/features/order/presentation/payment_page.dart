import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../seller/data/seller_repository.dart';
import '../../seller/models/seller_payment_method.dart';
import '../models/payment_proof.dart';
import '../providers/order_provider.dart';

class PaymentPage extends ConsumerStatefulWidget {
  final String externalReference;

  const PaymentPage({super.key, required this.externalReference});

  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  final _picker = ImagePicker();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  List<Map<String, dynamic>> _groupPayments = [];
  int _selectedIdx = 0;
  List<SellerPaymentMethod> _sellerMethods = [];
  String? _selectedMethodId;
  String? _qrisSignedUrl;
  List<PaymentProof> _proofs = [];
  String? _latestProofUrl;

  File? _pickedProofFile;
  DateTime _paidAt = DateTime.now();
  bool _loading = true;
  bool _submitting = false;
  bool _selectingMethod = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Map<String, dynamic>? get _currentPayment =>
      _groupPayments.isEmpty ? null : _groupPayments[_selectedIdx];

  Map<String, dynamic>? get _currentOrder {
    final p = _currentPayment;
    if (p == null) return null;
    final ord = p['orders'];
    return ord is Map ? Map<String, dynamic>.from(ord) : null;
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final repo = ref.read(orderRepositoryProvider);
      final pay = await repo.getPaymentByReference(widget.externalReference);
      if (pay == null) {
        if (mounted) {
          setState(() {
            _groupPayments = [];
            _loading = false;
          });
        }
        return;
      }

      final groupId = pay['checkout_group_id'] as String?;
      final group = groupId != null && groupId.isNotEmpty
          ? await repo.getCheckoutGroupPayments(groupId)
          : [pay];

      final initialIdx = group.indexWhere(
        (e) => e['external_reference'] == widget.externalReference,
      );

      if (!mounted) return;
      setState(() {
        _groupPayments = group.isEmpty ? [pay] : group;
        _selectedIdx = initialIdx >= 0 ? initialIdx : 0;
      });
      await _loadSelectedOrderDetails();
    } catch (e) {
      debugPrint('PaymentPage _loadData error: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _loadSelectedOrderDetails() async {
    final pay = _currentPayment;
    final ord = _currentOrder;
    if (pay == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    if (!mounted) return;
    final amount = (pay['amount'] as num?)?.toInt() ?? 0;
    _amountController.text = amount.toString();

    final sellerId =
        (pay['seller_id'] as String?) ?? (ord?['seller_id'] as String?) ?? '';
    final orderId =
        (pay['order_id'] as String?) ?? (ord?['id'] as String?) ?? '';

    final sellerRepo = ref.read(sellerRepositoryProvider);
    final orderRepo = ref.read(orderRepositoryProvider);

    final methods = sellerId.isNotEmpty
        ? await sellerRepo.getSellerPaymentMethods(sellerId, activeOnly: true)
        : <SellerPaymentMethod>[];
    final proofs = orderId.isNotEmpty
        ? await orderRepo.getPaymentProofs(orderId)
        : <PaymentProof>[];

    final existingMethodId =
        (ord?['payment_method_id'] as String?) ??
        (pay['payment_method_id'] as String?);
    String? chosenId = existingMethodId;
    if (chosenId == null && methods.isNotEmpty) {
      chosenId = methods.first.id;
    }

    final activeSnapshot = _resolveActiveSnapshot(
      chosenId,
      methods,
      ord?['payment_method_snapshot'] ?? pay['payment_method_snapshot'],
    );
    final qrisPath = activeSnapshot?['qris_image_path'] as String?;
    final qrisUrl = await sellerRepo.getQrisSignedUrl(qrisPath);
    final proofUrl = proofs.isNotEmpty
        ? await orderRepo.getPaymentProofSignedUrl(proofs.first.proofImagePath)
        : null;

    if (!mounted) return;
    setState(() {
      _sellerMethods = methods;
      _selectedMethodId = chosenId;
      _qrisSignedUrl = qrisUrl;
      _proofs = proofs;
      _latestProofUrl = proofUrl;
      _pickedProofFile = null;
      _paidAt = DateTime.now();
      _notesController.clear();
      _loading = false;
    });
  }

  Map<String, dynamic>? _resolveActiveSnapshot(
    String? methodId,
    List<SellerPaymentMethod> methods,
    Object? storedSnapshot,
  ) {
    if (storedSnapshot is Map &&
        (methodId == null || storedSnapshot['id'] == methodId)) {
      return Map<String, dynamic>.from(storedSnapshot);
    }
    if (methodId != null) {
      for (final m in methods) {
        if (m.id == methodId) return m.toSnapshotMap();
      }
    }
    if (storedSnapshot is Map) {
      return Map<String, dynamic>.from(storedSnapshot);
    }
    if (methods.isNotEmpty) return methods.first.toSnapshotMap();
    return null;
  }

  Future<void> _onSelectMethod(SellerPaymentMethod method) async {
    final ord = _currentOrder;
    final orderId = (ord?['id'] as String?) ?? '';
    final orderStatus = (ord?['status'] as String?) ?? '';
    if (_submitting ||
        _selectingMethod ||
        orderId.isEmpty ||
        (orderStatus != 'waiting_payment' &&
            orderStatus != 'pending_payment' &&
            orderStatus != 'payment_rejected')) {
      return;
    }

    final orderRepo = ref.read(orderRepositoryProvider);
    final sellerRepo = ref.read(sellerRepositoryProvider);
    setState(() => _selectingMethod = true);
    try {
      await orderRepo.selectPaymentMethod(
        orderId: orderId,
        paymentMethodId: method.id,
      );
      final currentPayment = await orderRepo.getPaymentByOrderId(orderId);
      final snapshot = currentPayment?['payment_method_snapshot'] as Map?;
      if (snapshot == null || snapshot['id'] != method.id) {
        throw StateError('Instruksi pembayaran terbaru belum tersedia.');
      }
      final qrisUrl = await sellerRepo.getQrisSignedUrl(
        snapshot['qris_image_path'] as String?,
      );
      if (!mounted) return;
      setState(() {
        final pay = _currentPayment!;
        pay['payment_method_snapshot'] = snapshot;
        (pay['orders'] as Map)['payment_method_snapshot'] = snapshot;
        _selectedMethodId = method.id;
        _qrisSignedUrl = qrisUrl;
      });
    } catch (e) {
      debugPrint('PaymentPage _onSelectMethod error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal memilih metode: $e')));
        await _loadData();
      }
    } finally {
      if (mounted) setState(() => _selectingMethod = false);
    }
  }

  Future<void> _pickProofImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _pickedProofFile = File(picked.path));
    }
  }

  Future<void> _submitProof() async {
    if (_submitting || _selectingMethod) return;
    final pay = _currentPayment;
    final ord = _currentOrder;
    if (pay == null || ord == null) return;

    final orderId = ord['id'] as String;
    final expectedAmount = (pay['amount'] as num?)?.toInt() ?? 0;
    final enteredAmount =
        int.tryParse(_amountController.text.replaceAll(RegExp(r'\D'), '')) ?? 0;

    if (_pickedProofFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih foto/screenshot bukti pembayaran.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (enteredAmount != expectedAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nominal harus sama persis dengan total tagihan (${CurrencyFormatter.format(expectedAmount)}).',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final methodId = _selectedMethodId;
    final paidAt = _paidAt;
    final notes = _notesController.text;
    setState(() => _submitting = true);
    try {
      final repo = ref.read(orderRepositoryProvider);
      final path = await repo.uploadPaymentProofFile(
        orderId: orderId,
        file: _pickedProofFile!,
      );
      await repo.submitPaymentProof(
        orderId: orderId,
        paymentMethodId: methodId,
        proofImagePath: path,
        paidAmount: enteredAmount,
        paidAt: paidAt,
        notes: notes,
      );

      if (!mounted) return;
      ref.invalidate(buyerOrdersProvider);
      ref.invalidate(orderDetailProvider(orderId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bukti pembayaran terkirim. Menunggu verifikasi penjual.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      await _loadData();
    } catch (e) {
      debugPrint('PaymentPage _submitProof error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunggah bukti: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pay = _currentPayment;
    final ord = _currentOrder;
    final orderStatus = (ord?['status'] as String?) ?? 'waiting_payment';
    final canUploadProof =
        orderStatus == 'waiting_payment' ||
        orderStatus == 'pending_payment' ||
        orderStatus == 'payment_rejected';
    final hasRejection =
        ord?['rejection_reason'] != null || orderStatus == 'payment_rejected';
    final snapshot = _resolveActiveSnapshot(
      _selectedMethodId,
      _sellerMethods,
      ord?['payment_method_snapshot'] ?? pay?['payment_method_snapshot'],
    );

    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Pembayaran Manual')),
      body: ResponsiveContainer(
        child: _loading
            ? const LoadingView(message: 'Memuat instruksi pembayaran...')
            : _loadFailed
            ? Center(
                child: TextButton(
                  onPressed: _loadData,
                  child: const Text('Gagal memuat pembayaran. Coba lagi'),
                ),
              )
            : pay == null
            ? const EmptyView(message: 'Data pembayaran tidak ditemukan.')
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_groupPayments.length > 1) ...[
                      const Text(
                        'Sub-Pesanan Per Penjual',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(_groupPayments.length, (i) {
                            final gp = _groupPayments[i];
                            final go = gp['orders'] as Map?;
                            final selected = i == _selectedIdx;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  '${go?['order_number'] ?? 'Order ${i + 1}'}',
                                ),
                                selected: selected,
                                onSelected: _submitting || _selectingMethod
                                    ? null
                                    : (_) async {
                                        setState(() {
                                          _selectedIdx = i;
                                          _loading = true;
                                        });
                                        try {
                                          await _loadSelectedOrderDetails();
                                        } catch (e) {
                                          if (!mounted) return;
                                          setState(() {
                                            _loading = false;
                                            _loadFailed = true;
                                          });
                                        }
                                      },
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSizes.radius),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${ord?['order_number'] ?? widget.externalReference}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              AppBadge(
                                code: orderStatus,
                                type: AppBadgeType.order,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (ord != null)
                            Text(
                              ord['product_title'] as String? ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          const SizedBox(height: 8),
                          Text(
                            CurrencyFormatter.format(
                              (pay['amount'] as num).toInt(),
                            ),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Batas waktu: ${pay['expires_at']}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasRejection &&
                        (ord?['rejection_reason'] != null ||
                            (_proofs.isNotEmpty &&
                                _proofs.first.rejectionReason != null))) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'Bukti ditolak penjual: ${ord?['rejection_reason'] ?? _proofs.first.rejectionReason}. Silakan unggah ulang bukti yang valid.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (canUploadProof && _sellerMethods.length > 1) ...[
                      const Text(
                        'Pilih Metode Pembayaran Penjual',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _sellerMethods.map((m) {
                          return ChoiceChip(
                            label: Text(m.methodName),
                            selected: m.id == _selectedMethodId,
                            onSelected: _submitting || _selectingMethod
                                ? null
                                : (_) => _onSelectMethod(m),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSizes.radius),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: _selectingMethod
                          ? const Text('Memuat instruksi pembayaran...')
                          : snapshot == null
                          ? const Text(
                              'Penjual belum mengatur metode pembayaran aktif. Silakan hubungi penjual melalui chat produk.',
                              style: TextStyle(color: AppColors.textSecondary),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Instruksi Pembayaran (${snapshot['method_name'] ?? 'Manual'})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (snapshot['bank_name'] != null)
                                  Text(
                                    'Bank / Penyedia: ${snapshot['bank_name']}',
                                  ),
                                if (snapshot['account_number'] != null)
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'No. Rekening: ${snapshot['account_number']}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text:
                                                  snapshot['account_number']
                                                      as String,
                                            ),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Nomor rekening disalin.',
                                                  ),
                                                ),
                                              );
                                        },
                                        icon: const Icon(Icons.copy, size: 16),
                                        label: const Text('Salin'),
                                      ),
                                    ],
                                  ),
                                if (snapshot['account_holder'] != null)
                                  Text(
                                    'Atas Nama: ${snapshot['account_holder']}',
                                  ),
                                if (_qrisSignedUrl != null) ...[
                                  const SizedBox(height: 10),
                                  Center(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        _qrisSignedUrl!,
                                        height: 220,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ],
                                if (snapshot['instructions'] != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    snapshot['instructions'] as String,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                    if (_latestProofUrl != null) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Bukti Pembayaran Terakhir',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          _latestProofUrl!,
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                    if (canUploadProof &&
                        !_selectingMethod &&
                        snapshot != null) ...[
                      const SizedBox(height: 18),
                      const Text(
                        'Unggah Bukti Pembayaran',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : _pickProofImage,
                        icon: const Icon(Icons.upload_file),
                        label: Text(
                          _pickedProofFile != null
                              ? 'Foto Bukti Dipilih (Ketuk untuk ganti)'
                              : 'Pilih Foto / Screenshot Bukti Transfer *',
                        ),
                      ),
                      if (_pickedProofFile != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            _pickedProofFile!,
                            height: 180,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Nominal Pembayaran (Rp) *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        title: const Text('Waktu Pembayaran'),
                        subtitle: Text(
                          DateFormat(
                            'dd MMM yyyy, HH:mm',
                            'id_ID',
                          ).format(_paidAt),
                        ),
                        trailing: const Icon(Icons.access_time),
                        onTap: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.fromDateTime(_paidAt),
                          );
                          if (time != null && mounted) {
                            setState(() {
                              _paidAt = DateTime(
                                _paidAt.year,
                                _paidAt.month,
                                _paidAt.day,
                                time.hour,
                                time.minute,
                              );
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Catatan (Opsional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        text: 'Kirim Bukti Pembayaran',
                        isLoading: _submitting,
                        onPressed: _submitting ? null : _submitProof,
                      ),
                    ],
                    const SizedBox(height: 12),
                    AppButton(
                      text: 'Lihat Daftar Pesanan Saya',
                      variant: AppButtonVariant.outline,
                      onPressed: () => context.go(AppRoutes.myOrders),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
