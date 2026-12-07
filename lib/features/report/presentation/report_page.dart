import '../../../core/widgets/loopin_brand.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/report.dart';
import '../providers/report_provider.dart';

class ReportPage extends ConsumerStatefulWidget {
  final String targetType; // 'product' atau 'user'
  final String? productId;
  final String? reportedUserId;
  final String targetLabel;

  const ReportPage({
    super.key,
    required this.targetType,
    this.productId,
    this.reportedUserId,
    required this.targetLabel,
  });

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  String _selectedReason = 'spam';
  final _descController = TextEditingController();
  bool _isSubmitting = false;

  final Map<String, String> _reasonLabels = {
    'spam': 'Spam / Iklan Mengganggu',
    'fraud': 'Indikasi Penipuan / Akun Palsu',
    'prohibited_item': 'Barang Terlarang / Ilegal',
    'inappropriate_content': 'Konten Tidak Pantas / Asusila',
    'wrong_info': 'Informasi Palsu / Foto Menyesatkan',
    'other': 'Lainnya',
  };

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final authUser = ref.read(authStateProvider).asData?.value;
    if (authUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan masuk terlebih dahulu.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final now = DateTime.now();
      final report = Report(
        id: const Uuid().v4(),
        reporterId: authUser.uid,
        targetType: widget.targetType,
        productId: widget.productId,
        reportedUserId: widget.reportedUserId,
        targetLabel: widget.targetLabel,
        reason: _selectedReason,
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        status: 'pending',
        createdAt: now,
        updatedAt: now,
      );

      final controller = ref.read(reportControllerProvider.notifier);
      await controller.submitReport(report);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.reportSuccess),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirimkan laporan: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: LoopinAppBar(title: const Text(AppStrings.reportTitle)),
      body: ResponsiveContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Target Info Card
              Container(
                padding: const EdgeInsets.all(AppSizes.s12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSizes.radius),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.report_problem_outlined, size: 24),
                    const SizedBox(width: AppSizes.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.targetType == 'product'
                                ? 'Melaporkan Produk:'
                                : 'Melaporkan Pengguna:',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.targetLabel,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.s20),

              // Alasan Laporan
              const Text(
                AppStrings.reportReasonLabel,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSizes.s8),

              RadioGroup<String>(
                groupValue: _selectedReason,
                onChanged: (val) {
                  if (val != null) setState(() => _selectedReason = val);
                },
                child: Column(
                  children: AppConstants.reportReasons.map((reason) {
                    final label = _reasonLabels[reason] ?? reason;
                    return RadioListTile<String>(
                      title: Text(label, style: const TextStyle(fontSize: 13)),
                      value: reason,
                      contentPadding: EdgeInsets.zero,
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: AppSizes.s16),

              // Keterangan Tambahan Opsional
              AppTextField(
                controller: _descController,
                label: AppStrings.reportDescLabel,
                hint: 'Jelaskan rincian permasalahan jika diperlukan...',
                maxLines: 4,
                maxLength: AppConstants.maxReportDescLength,
              ),
              const SizedBox(height: AppSizes.s24),

              AppButton(
                text: 'Kirim Laporan',
                isLoading: _isSubmitting,
                onPressed: _handleSubmit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
