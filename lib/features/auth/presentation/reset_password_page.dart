import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../providers/auth_provider.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _busy = false;
  bool _saved = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save(String userId) async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final repository = ref.read(authRepositoryProvider);
    setState(() => _busy = true);
    try {
      await repository.updateRecoveredPassword(
        userId: userId,
        password: _password.text,
      );
      if (!mounted) return;
      _password.clear();
      _confirmation.clear();
      setState(() => _saved = true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan kata sandi. $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).endPasswordRecovery();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menutup sesi. Coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(passwordRecoveryProvider).asData?.value;
    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Buat Kata Sandi Baru')),
      body: ResponsiveContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.s20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_saved)
                  const Text('Kata sandi berhasil diperbarui.')
                else ...[
                  AppTextField(
                    controller: _password,
                    label: 'Kata Sandi Baru',
                    isPassword: true,
                    validator: Validators.validatePassword,
                  ),
                  const SizedBox(height: AppSizes.s16),
                  AppTextField(
                    controller: _confirmation,
                    label: 'Ulangi Kata Sandi Baru',
                    isPassword: true,
                    validator: (value) => value == _password.text
                        ? null
                        : 'Konfirmasi kata sandi tidak cocok.',
                  ),
                  const SizedBox(height: AppSizes.s24),
                  AppButton(
                    text: 'Simpan Kata Sandi',
                    onPressed: userId == null ? null : () => _save(userId),
                    isLoading: _busy,
                  ),
                ],
                const SizedBox(height: AppSizes.s12),
                TextButton(
                  onPressed: _busy ? null : _leave,
                  child: Text(_saved ? 'Kembali ke Halaman Masuk' : 'Batalkan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
