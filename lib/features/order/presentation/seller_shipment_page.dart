import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../providers/order_provider.dart';

class SellerShipmentPage extends ConsumerStatefulWidget {
  final String orderId;

  const SellerShipmentPage({super.key, required this.orderId});

  @override
  ConsumerState<SellerShipmentPage> createState() => _SellerShipmentPageState();
}

class _SellerShipmentPageState extends ConsumerState<SellerShipmentPage> {
  final _formKey = GlobalKey<FormState>();
  final _trackingController = TextEditingController();
  final _picker = ImagePicker();

  static const _couriers = {
    'JNE': 'JNE',
    'J&T': 'J&T Express',
    'SiCepat': 'SiCepat',
    'AnterAja': 'AnterAja',
  };

  String? _courier;
  File? _prePackFile;
  File? _packedFile;
  File? _labelFile;
  bool _submitting = false;

  @override
  void dispose() {
    _trackingController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ValueChanged<File> onPicked) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 82,
    );
    if (picked != null && mounted) {
      onPicked(File(picked.path));
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    if (_prePackFile == null || _packedFile == null || _labelFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wajib melampirkan 3 foto bukti: barang sebelum dikemas, paket, dan label pengiriman.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final repo = ref.read(orderRepositoryProvider);
      final courier = _effectiveCourier;
      final trackingNumber = _trackingController.text.trim();
      final prePack = _prePackFile!;
      final packed = _packedFile!;
      final label = _labelFile!;
      final prePath = await repo.uploadEvidenceFile(
        orderId: widget.orderId,
        file: prePack,
        prefix: 'pre_pack',
      );
      final packPath = await repo.uploadEvidenceFile(
        orderId: widget.orderId,
        file: packed,
        prefix: 'packed',
      );
      final labelPath = await repo.uploadEvidenceFile(
        orderId: widget.orderId,
        file: label,
        prefix: 'label',
      );

      await repo.sellerSubmitShipment(
        orderId: widget.orderId,
        courier: courier,
        trackingNumber: trackingNumber,
        prePackPath: prePath,
        packedPath: packPath,
        labelPath: labelPath,
      );

      if (mounted) {
        ref.invalidate(orderDetailProvider(widget.orderId));
        ref.invalidate(sellerOrdersProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bukti pengiriman & resi berhasil disimpan.'),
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  String get _effectiveCourier {
    final courier =
        _courier ??
        ref.read(orderDetailProvider(widget.orderId)).asData?.value?.courier;
    return _couriers.containsKey(courier) ? courier! : 'JNE';
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(orderDetailProvider(widget.orderId));
    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Kirim & Bukti Pengemasan')),
      body: ResponsiveContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.s16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey(_effectiveCourier),
                  initialValue: _effectiveCourier,
                  decoration: const InputDecoration(labelText: 'Ekspedisi'),
                  items: [
                    for (final entry in _couriers.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: (v) => setState(() => _courier = v ?? 'JNE'),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _trackingController,
                  label: 'Nomor Resi Pengiriman',
                  hint: 'Masukkan nomor resi asli dari kurir',
                  validator: (v) => v == null || v.trim().length < 5
                      ? 'Nomor resi wajib diisi'
                      : null,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Bukti Pengemasan (Wajib 3 Foto)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 10),
                _EvidencePickerTile(
                  label: '1. Foto Barang Sebelum Dikemas',
                  file: _prePackFile,
                  onTap: () =>
                      _pickPhoto((f) => setState(() => _prePackFile = f)),
                ),
                const SizedBox(height: 10),
                _EvidencePickerTile(
                  label: '2. Foto Paket Sudah Dikemas',
                  file: _packedFile,
                  onTap: () =>
                      _pickPhoto((f) => setState(() => _packedFile = f)),
                ),
                const SizedBox(height: 10),
                _EvidencePickerTile(
                  label: '3. Foto Label Pengiriman / Resi',
                  file: _labelFile,
                  onTap: () =>
                      _pickPhoto((f) => setState(() => _labelFile = f)),
                ),
                const SizedBox(height: 24),
                AppButton(
                  text: 'Simpan Resi & Kirim Pesanan',
                  isLoading: _submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EvidencePickerTile extends StatelessWidget {
  final String label;
  final File? file;
  final VoidCallback onTap;

  const _EvidencePickerTile({
    required this.label,
    required this.file,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radius),
          border: Border.all(
            color: file != null ? AppColors.success : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              file != null ? Icons.check_circle : Icons.add_a_photo_outlined,
              color: file != null ? AppColors.success : AppColors.primaryDeep,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                file != null ? '$label (Terpilih)' : label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.upload_file),
          ],
        ),
      ),
    );
  }
}
