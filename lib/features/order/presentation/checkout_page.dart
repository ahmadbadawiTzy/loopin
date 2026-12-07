import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/logging/app_logger.dart';
import '../../auth/models/user_profile.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/data/cart_repository.dart';
import '../../catalog/models/product.dart';
import '../providers/order_provider.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  final List<Product> products;

  const CheckoutPage({super.key, required this.products});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  static const _prefNameKey = 'checkout_recipient_name';
  static const _prefPhoneKey = 'checkout_recipient_phone';
  static const _prefAddressKey = 'checkout_shipping_address';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final String _idempotencyKey = const Uuid().v4();

  String _courier = 'JNE';
  String _paymentMethod = 'qris';
  bool _isSubmitting = false;

  Future<void> _loadSavedAddress(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted ||
          ref.read(currentUserProfileProvider).asData?.value?.uid !=
              profile.uid) {
        return;
      }
      if (_nameController.text.isEmpty) {
        _nameController.text =
            prefs.getString('${profile.uid}.$_prefNameKey') ?? profile.fullName;
      }
      if (_phoneController.text.isEmpty) {
        _phoneController.text =
            prefs.getString('${profile.uid}.$_prefPhoneKey') ?? '';
      }
      if (_addressController.text.isEmpty) {
        _addressController.text =
            prefs.getString('${profile.uid}.$_prefAddressKey') ?? '';
      }
    } catch (error) {
      AppLogger.warning('Gagal membaca alamat checkout lokal', error);
    }
  }

  Future<void> _saveAddressForNextOrder(
    String uid,
    String recipient,
    String phone,
    String address,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$uid.$_prefNameKey', recipient);
      await prefs.setString('$uid.$_prefPhoneKey', phone);
      await prefs.setString('$uid.$_prefAddressKey', address);
    } catch (error) {
      AppLogger.warning('Gagal menyimpan alamat checkout lokal', error);
    }
  }

  @override
  void initState() {
    super.initState();
    final profile = ref.read(currentUserProfileProvider).asData?.value;
    if (profile != null) unawaited(_loadSavedAddress(profile));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitCheckout() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    if (widget.products.isEmpty) return;

    setState(() => _isSubmitting = true);
    final uid = ref.read(currentUserProfileProvider).asData?.value?.uid;
    final recipient = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();
    try {
      final result = await ref
          .read(orderRepositoryProvider)
          .checkoutItems(
            productIds: widget.products.map((p) => p.id).toList(),
            recipientName: recipient,
            recipientPhone: phone,
            shippingAddress: address,
            courier: _courier,
            paymentMethod: _paymentMethod,
            notes: _notesController.text,
            idempotencyKey: _idempotencyKey,
          );

      if (uid != null) {
        unawaited(_saveAddressForNextOrder(uid, recipient, phone, address));
      }
      if (!mounted) return;
      ref.invalidate(cartItemsProvider);
      ref.invalidate(buyerOrdersProvider);

      context.pushReplacement('/payment/${result.externalReference}');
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
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentUserProfileProvider, (previous, next) {
      final prior = previous?.asData?.value;
      final profile = next.asData?.value;
      if (prior?.uid == profile?.uid) return;
      if (prior != null) {
        _nameController.clear();
        _phoneController.clear();
        _addressController.clear();
        _notesController.clear();
      }
      if (profile != null) unawaited(_loadSavedAddress(profile));
    });

    final subtotal = widget.products.fold<int>(0, (s, p) => s + p.price);
    final shippingCost = widget.products.length * 15000;
    final serviceFee = widget.products.length * 2500;
    final total = subtotal + shippingCost + serviceFee;

    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Checkout')),
      body: ResponsiveContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.s16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Alamat & Penerima',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s12),
                AppTextField(
                  controller: _nameController,
                  label: 'Nama Penerima',
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: AppSizes.s12),
                AppTextField(
                  controller: _phoneController,
                  label: 'Nomor Telepon',
                  hint: '08xxxxxxxxxx',
                  keyboardType: TextInputType.phone,
                  validator: (v) => v == null || v.trim().length < 9
                      ? 'Nomor tidak valid'
                      : null,
                ),
                const SizedBox(height: AppSizes.s12),
                AppTextField(
                  controller: _addressController,
                  label: 'Alamat Pengiriman Lengkap',
                  maxLines: 3,
                  validator: (v) => v == null || v.trim().length < 10
                      ? 'Alamat terlalu singkat'
                      : null,
                ),
                const SizedBox(height: AppSizes.s16),
                const Text(
                  'Ekspedisi & Pembayaran Manual',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s10),
                DropdownButtonFormField<String>(
                  initialValue: _courier,
                  decoration: const InputDecoration(labelText: 'Ekspedisi'),
                  items: const [
                    DropdownMenuItem(value: 'JNE', child: Text('JNE Reguler')),
                    DropdownMenuItem(value: 'J&T', child: Text('J&T Express')),
                    DropdownMenuItem(
                      value: 'SiCepat',
                      child: Text('SiCepat REG'),
                    ),
                    DropdownMenuItem(
                      value: 'AnterAja',
                      child: Text('AnterAja'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _courier = v ?? 'JNE'),
                ),
                const SizedBox(height: AppSizes.s12),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'Preferensi Pembayaran ke Penjual',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'qris',
                      child: Text('QRIS Penjual'),
                    ),
                    DropdownMenuItem(
                      value: 'bank_transfer',
                      child: Text('Transfer Bank Penjual'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _paymentMethod = v ?? 'qris'),
                ),
                const SizedBox(height: AppSizes.s12),
                AppTextField(
                  controller: _notesController,
                  label: 'Catatan untuk Penjual (Opsional)',
                  maxLines: 2,
                ),
                const SizedBox(height: AppSizes.s20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Rincian Pembayaran',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _summaryRow(
                        'Harga Produk (${widget.products.length} item)',
                        CurrencyFormatter.format(subtotal),
                      ),
                      _summaryRow(
                        'Ongkos Kirim',
                        CurrencyFormatter.format(shippingCost),
                      ),
                      _summaryRow(
                        'Biaya Layanan',
                        CurrencyFormatter.format(serviceFee),
                      ),
                      const Divider(height: 18, color: AppColors.border),
                      _summaryRow(
                        'Total Pembayaran',
                        CurrencyFormatter.format(total),
                        bold: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.s24),
                AppButton(
                  text: 'Buat Pesanan & Bayar',
                  isLoading: _isSubmitting,
                  onPressed: _submitCheckout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 15 : 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              fontSize: bold ? 15 : 13,
              color: bold ? AppColors.primaryDeep : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
