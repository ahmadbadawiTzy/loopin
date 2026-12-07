import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/route_names.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/seller_repository.dart';

class SellerSetupPage extends ConsumerStatefulWidget {
  const SellerSetupPage({super.key});

  @override
  ConsumerState<SellerSetupPage> createState() => _SellerSetupPageState();
}

class _SellerSetupPageState extends ConsumerState<SellerSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _storeNameController = TextEditingController();
  final _descController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _storeNameController.dispose();
    _descController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _sync(SellerProfile? p) {
    if (_initialized || p == null) return;
    _storeNameController.text = p.storeName;
    _descController.text = p.storeDescription ?? '';
    _phoneController.text = p.contactPhone ?? '';
    _addressController.text = p.originAddress;
    _cityController.text = p.originCity ?? '';
    _initialized = true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(sellerRepositoryProvider)
          .upsertSellerProfile(
            sellerId: user.uid,
            storeName: _storeNameController.text,
            storeDescription: _descController.text,
            contactPhone: _phoneController.text,
            originAddress: _addressController.text,
            originCity: _cityController.text,
          );
      ref.invalidate(mySellerProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil toko berhasil disimpan.'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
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
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(mySellerProfileProvider);

    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Profil Toko')),
      body: ResponsiveContainer(
        child: profileAsync.when(
          loading: () => const LoadingView(message: 'Memuat profil toko...'),
          error: (e, _) => ErrorView(message: e.toString()),
          data: (existing) {
            _sync(existing);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.s16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _storeNameController,
                      label: 'Nama Toko *',
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _descController,
                      label: 'Deskripsi Toko',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _phoneController,
                      label: 'Kontak Toko / WhatsApp',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _addressController,
                      label: 'Alamat Asal Pengiriman *',
                      maxLines: 2,
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _cityController,
                      label: 'Kota Asal',
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push(AppRoutes.sellerPaymentMethods),
                      icon: const Icon(Icons.qr_code_2_outlined),
                      label: const Text(
                        'Atur Metode Pembayaran (QRIS / Rekening)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      text: 'Simpan Profil Toko',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
