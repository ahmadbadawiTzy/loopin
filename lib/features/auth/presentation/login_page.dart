import '../../../core/widgets/loopin_brand.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../providers/auth_provider.dart';

class LoginPage extends ConsumerStatefulWidget {
  final int initialTabIndex; // 0: Masuk, 1: Daftar

  const LoginPage({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Form Masuk
  final _loginFormKey = GlobalKey<FormState>();
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  // Form Daftar
  final _registerFormKey = GlobalKey<FormState>();
  final _registerNameController = TextEditingController();
  final _registerEmailController = TextEditingController();
  final _registerPasswordController = TextEditingController();
  final _registerConfirmPasswordController = TextEditingController();
  bool _agreeToPolicy = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _registerNameController.dispose();
    _registerEmailController.dispose();
    _registerPasswordController.dispose();
    _registerConfirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;

    final controller = ref.read(authControllerProvider.notifier);
    await controller.signIn(
      email: _loginEmailController.text,
      password: _loginPasswordController.text,
    );

    if (!mounted) return;
    final state = ref.read(authControllerProvider);

    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.error.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final profile = await ref
          .read(currentUserProfileProvider.future)
          .catchError((_) => null);
      if (!mounted) return;
      context.go(
        profile != null && profile.isAdmin && profile.isActive
            ? AppRoutes.adminDashboard
            : AppRoutes.home,
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final controller = ref.read(authControllerProvider.notifier);
    await controller.signInWithGoogle();

    if (!mounted) return;
    final state = ref.read(authControllerProvider);

    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.error.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final profile = await ref
          .read(currentUserProfileProvider.future)
          .catchError((_) => null);
      if (!mounted) return;
      context.go(
        profile != null && profile.isAdmin && profile.isActive
            ? AppRoutes.adminDashboard
            : AppRoutes.home,
      );
    }
  }

  Future<void> _handleRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;

    if (_registerPasswordController.text !=
        _registerConfirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konfirmasi kata sandi tidak cocok.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!_agreeToPolicy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Anda wajib menyetujui Kebijakan Privasi dan Syarat Penggunaan.',
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final controller = ref.read(authControllerProvider.notifier);
    await controller.register(
      email: _registerEmailController.text,
      password: _registerPasswordController.text,
      fullName: _registerNameController.text,
    );

    if (!mounted) return;
    final state = ref.read(authControllerProvider);

    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.error.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final signedIn = ref.read(authRepositoryProvider).currentUser != null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            signedIn
                ? 'Pendaftaran berhasil! Selamat datang di Loopin.'
                : 'Periksa email Anda untuk mengonfirmasi pendaftaran.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (signedIn) {
        context.go(AppRoutes.home);
      } else {
        _tabController.animateTo(0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      appBar: LoopinAppBar(
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelColor: AppColors.primaryDeep,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'Masuk'),
            Tab(text: 'Daftar'),
          ],
        ),
      ),
      body: ResponsiveContainer(
        child: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Form Masuk
            SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.s20),
              child: Form(
                key: _loginFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSizes.s12),
                    const Text(
                      AppStrings.loginTitle,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s4),
                    const Text(
                      AppStrings.loginSubtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s24),

                    AppTextField(
                      controller: _loginEmailController,
                      label: AppStrings.emailLabel,
                      hint: AppStrings.emailHint,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.validateEmail,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppTextField(
                      controller: _loginPasswordController,
                      label: AppStrings.passwordLabel,
                      hint: AppStrings.passwordHint,
                      isPassword: true,
                      validator: Validators.validatePassword,
                    ),
                    const SizedBox(height: AppSizes.s8),

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push(AppRoutes.forgotPassword),
                        child: const Text(
                          AppStrings.forgotPassword,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppButton(
                      text: AppStrings.loginButton,
                      isLoading: isLoading,
                      onPressed: _handleLogin,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.s8,
                          ),
                          child: Text(
                            'atau',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppButton(
                      text: 'Masuk dengan Google',
                      variant: AppButtonVariant.outline,
                      icon: Icons.g_mobiledata,
                      isLoading: isLoading,
                      onPressed: _handleGoogleSignIn,
                    ),
                    const SizedBox(height: AppSizes.s24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          AppStrings.noAccount,
                          style: TextStyle(fontSize: 13),
                        ),
                        TextButton(
                          onPressed: () => _tabController.animateTo(1),
                          child: const Text(
                            'Daftar Sekarang',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Tab 2: Form Daftar
            SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.s20),
              child: Form(
                key: _registerFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSizes.s12),
                    const Text(
                      AppStrings.registerTitle,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s4),
                    const Text(
                      AppStrings.registerSubtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s24),

                    AppTextField(
                      controller: _registerNameController,
                      label: AppStrings.fullNameLabel,
                      hint: AppStrings.fullNameHint,
                      validator: Validators.validateFullName,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppTextField(
                      controller: _registerEmailController,
                      label: AppStrings.emailLabel,
                      hint: AppStrings.emailHint,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.validateEmail,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppTextField(
                      controller: _registerPasswordController,
                      label: AppStrings.passwordLabel,
                      hint: AppStrings.passwordHint,
                      isPassword: true,
                      validator: Validators.validatePassword,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppTextField(
                      controller: _registerConfirmPasswordController,
                      label: 'Konfirmasi Kata Sandi',
                      hint: 'Ketik ulang kata sandi',
                      isPassword: true,
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Konfirmasi kata sandi wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.s16),

                    // Persetujuan Kebijakan Privasi
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _agreeToPolicy,
                          activeColor: AppColors.primary,
                          onChanged: (val) {
                            setState(() => _agreeToPolicy = val ?? false);
                          },
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Wrap(
                              children: [
                                const Text(
                                  'Saya menyetujui ',
                                  style: TextStyle(fontSize: 12),
                                ),
                                InkWell(
                                  onTap: () =>
                                      context.push(AppRoutes.termsOfService),
                                  child: const Text(
                                    AppStrings.termsOfService,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                const Text(
                                  ' dan ',
                                  style: TextStyle(fontSize: 12),
                                ),
                                InkWell(
                                  onTap: () =>
                                      context.push(AppRoutes.privacyPolicy),
                                  child: const Text(
                                    AppStrings.privacyPolicy,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                const Text(
                                  ' Loopin.',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.s20),

                    AppButton(
                      text: AppStrings.registerButton,
                      isLoading: isLoading,
                      onPressed: _handleRegister,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.s8,
                          ),
                          child: Text(
                            'atau',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppButton(
                      text: 'Daftar dengan Google',
                      variant: AppButtonVariant.outline,
                      icon: Icons.g_mobiledata,
                      isLoading: isLoading,
                      onPressed: _handleGoogleSignIn,
                    ),
                    const SizedBox(height: AppSizes.s24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          AppStrings.haveAccount,
                          style: TextStyle(fontSize: 13),
                        ),
                        TextButton(
                          onPressed: () => _tabController.animateTo(0),
                          child: const Text(
                            'Masuk Sekarang',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
