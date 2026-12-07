import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/seller_repository.dart';
import '../models/seller_payment_method.dart';

class SellerPaymentMethodsPage extends ConsumerWidget {
  const SellerPaymentMethodsPage({super.key});

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    SellerPaymentMethod? existing,
  }) async {
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _PaymentMethodEditorSheet(
        sellerId: user.uid,
        existing: existing,
        onSaved: () {
          ref.invalidate(myPaymentMethodsProvider);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).asData?.value;
    final methodsAsync = ref.watch(myPaymentMethodsProvider);

    return Scaffold(
      appBar: LoopinAppBar(
        title: const Text('Metode Pembayaran Toko'),
        actions: [
          IconButton(
            tooltip: 'Tambah Metode',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _openEditor(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Metode'),
      ),
      body: ResponsiveContainer(
        child: methodsAsync.when(
          loading: () =>
              const LoadingView(message: 'Memuat metode pembayaran toko...'),
          error: (e, _) => ErrorView(
            message: 'Gagal memuat metode pembayaran: $e',
            onRetry: () => ref.invalidate(myPaymentMethodsProvider),
          ),
          data: (methods) {
            if (methods.isEmpty) {
              return EmptyView(
                message: 'Belum ada metode pembayaran. Tambahkan QRIS atau rekening bank agar pembeli dapat membayar langsung ke toko Anda.',
                buttonText: 'Tambah Metode Pembayaran',
                onButtonPressed: () => _openEditor(context, ref),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(myPaymentMethodsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.s16,
                  AppSizes.s16,
                  AppSizes.s16,
                  88,
                ),
                itemCount: methods.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final m = methods[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      border: Border.all(
                        color: m.isActive
                            ? AppColors.primary.withValues(alpha: 0.4)
                            : AppColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              m.isQris
                                  ? Icons.qr_code_2_rounded
                                  : Icons.account_balance_outlined,
                              color: m.isActive
                                  ? AppColors.primaryDeep
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.methodName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    m.methodType.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: m.isActive,
                              onChanged: user == null
                                  ? null
                                  : (val) async {
                                      try {
                                        await ref
                                            .read(sellerRepositoryProvider)
                                            .togglePaymentMethod(
                                              id: m.id,
                                              sellerId: user.uid,
                                              isActive: val,
                                            );
                                        ref.invalidate(
                                          myPaymentMethodsProvider,
                                        );
                                        ref.invalidate(
                                          sellerActivePaymentMethodsProvider(
                                            user.uid,
                                          ),
                                        );
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                SnackBar(
                                                  content: Text('Gagal: $e'),
                                                ),
                                              );
                                        }
                                      }
                                    },
                            ),
                          ],
                        ),
                        if (m.bankName != null || m.accountNumber != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            '${m.bankName ?? ''} ${m.accountNumber ?? ''}'
                                .trim(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                        if (m.accountHolder != null)
                          Text(
                            'a.n. ${m.accountHolder}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        if (m.instructions != null &&
                            m.instructions!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            m.instructions!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () =>
                                  _openEditor(context, ref, existing: m),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Edit'),
                            ),
                            TextButton.icon(
                              onPressed: user == null
                                  ? null
                                  : () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (dCtx) => AlertDialog(
                                          title: const Text(
                                            'Hapus Metode Pembayaran?',
                                          ),
                                          content: Text(
                                            'Metode "${m.methodName}" akan dihapus dari daftar aktif toko. Pesanan lama tetap menyimpan snapshot metode ini.',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(dCtx, false),
                                              child: const Text('Batal'),
                                            ),
                                            FilledButton(
                                              onPressed: () =>
                                                  Navigator.pop(dCtx, true),
                                              child: const Text('Hapus'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm != true) return;
                                      try {
                                        await ref
                                            .read(sellerRepositoryProvider)
                                            .deletePaymentMethod(
                                              id: m.id,
                                              sellerId: user.uid,
                                            );
                                        ref.invalidate(
                                          myPaymentMethodsProvider,
                                        );
                                        ref.invalidate(
                                          sellerActivePaymentMethodsProvider(
                                            user.uid,
                                          ),
                                        );
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text('Gagal hapus: $e'),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: AppColors.error,
                              ),
                              label: const Text(
                                'Hapus',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PaymentMethodEditorSheet extends ConsumerStatefulWidget {
  final String sellerId;
  final SellerPaymentMethod? existing;
  final VoidCallback onSaved;

  const _PaymentMethodEditorSheet({
    required this.sellerId,
    this.existing,
    required this.onSaved,
  });

  @override
  ConsumerState<_PaymentMethodEditorSheet> createState() =>
      _PaymentMethodEditorSheetState();
}

class _PaymentMethodEditorSheetState
    extends ConsumerState<_PaymentMethodEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late String _methodType;
  late final TextEditingController _methodNameCtrl;
  late final TextEditingController _bankNameCtrl;
  late final TextEditingController _accountNumberCtrl;
  late final TextEditingController _accountHolderCtrl;
  late final TextEditingController _instructionsCtrl;

  File? _qrisFile;
  String? _existingQrisPath;
  bool _isActive = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _methodType = e?.methodType ?? 'bank_transfer';
    _methodNameCtrl = TextEditingController(text: e?.methodName ?? '');
    _bankNameCtrl = TextEditingController(text: e?.bankName ?? '');
    _accountNumberCtrl = TextEditingController(text: e?.accountNumber ?? '');
    _accountHolderCtrl = TextEditingController(text: e?.accountHolder ?? '');
    _instructionsCtrl = TextEditingController(text: e?.instructions ?? '');
    _existingQrisPath = e?.qrisImagePath;
    _isActive = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _methodNameCtrl.dispose();
    _bankNameCtrl.dispose();
    _accountNumberCtrl.dispose();
    _accountHolderCtrl.dispose();
    _instructionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickQris() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      maxHeight: 1400,
      imageQuality: 90,
    );
    if (picked != null) {
      setState(() => _qrisFile = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_methodType == 'qris' &&
        _qrisFile == null &&
        (_existingQrisPath == null || _existingQrisPath!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto kode QRIS wajib diunggah.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(sellerRepositoryProvider);
      var qrisPath = _existingQrisPath;
      if (_methodType == 'qris' && _qrisFile != null) {
        qrisPath = await repo.uploadQrisImage(
          sellerId: widget.sellerId,
          file: _qrisFile!,
        );
      }

      await repo.savePaymentMethod(
        id: widget.existing?.id,
        sellerId: widget.sellerId,
        methodType: _methodType,
        methodName: _methodNameCtrl.text,
        bankName: _bankNameCtrl.text,
        accountNumber: _accountNumberCtrl.text,
        accountHolder: _accountHolderCtrl.text,
        qrisImagePath: _methodType == 'qris' ? qrisPath : null,
        instructions: _instructionsCtrl.text,
        isActive: _isActive,
      );

      widget.onSaved();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('SellerPaymentMethodsPage _save error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan metode: $e'),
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existing == null
                    ? 'Tambah Metode Pembayaran'
                    : 'Edit Metode Pembayaran',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _methodType,
                decoration: const InputDecoration(
                  labelText: 'Jenis Pembayaran',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'bank_transfer',
                    child: Text('Transfer Bank'),
                  ),
                  DropdownMenuItem(value: 'qris', child: Text('QRIS')),
                  DropdownMenuItem(value: 'e_wallet', child: Text('E-Wallet')),
                  DropdownMenuItem(value: 'other', child: Text('Lainnya')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _methodType = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _methodNameCtrl,
                decoration: InputDecoration(
                  labelText: 'Nama Metode *',
                  hintText: _methodType == 'qris'
                      ? 'Contoh: QRIS Toko Loopin'
                      : 'Contoh: Transfer BCA',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              if (_methodType == 'qris') ...[
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickQris,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(
                    _qrisFile != null
                        ? 'QRIS Baru Dipilih'
                        : (_existingQrisPath != null
                              ? 'Ganti Gambar QRIS'
                              : 'Unggah Gambar QRIS *'),
                  ),
                ),
                if (_qrisFile != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      _qrisFile!,
                      height: 180,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
              ],
              if (_methodType != 'qris') ...[
                TextFormField(
                  controller: _bankNameCtrl,
                  decoration: InputDecoration(
                    labelText: _methodType == 'bank_transfer'
                        ? 'Nama Bank *'
                        : 'Penyedia (Contoh: GoPay/OVO/DANA) *',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _accountNumberCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: _methodType == 'bank_transfer'
                        ? 'Nomor Rekening *'
                        : 'Nomor Akun / HP *',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().length < 5)
                      ? 'Nomor tidak valid'
                      : null,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _accountHolderCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Pemilik Rekening / QRIS',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (_methodType != 'qris' && (v == null || v.trim().isEmpty))
                    ? 'Nama pemilik wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _instructionsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Instruksi Pembayaran (Opsional)',
                  hintText: 'Contoh: Sertakan nomor pesanan di berita transfer',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktifkan Metode Ini'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
              const SizedBox(height: 12),
              AppButton(
                text: 'Simpan Metode Pembayaran',
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
