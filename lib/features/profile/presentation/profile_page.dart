import '../../../core/widgets/loopin_brand.dart';

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/providers/auth_provider.dart';
import '../../chat/data/chat_repository.dart';
import '../../report/providers/blocked_users_provider.dart';
import '../providers/profile_provider.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _cityController = TextEditingController();
  final _picker = ImagePicker();
  String? _loadedUid;
  String? _loadedFullName;
  String? _loadedCity;
  String? _loadedWhatsapp;
  bool _isSaving = false;
  bool _isUploadingAvatar = false;
  bool _isDeletingAccount = false;

  @override
  void dispose() {
    _nameController.dispose();
    _whatsappController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _syncProfileControllers(UserProfile profile, String? whatsapp) {
    if (_loadedUid != profile.uid) {
      _nameController.text = profile.fullName;
      _cityController.text = profile.city ?? '';
      _whatsappController.text = whatsapp ?? '';
      _loadedUid = profile.uid;
      _loadedFullName = profile.fullName;
      _loadedCity = profile.city ?? '';
      _loadedWhatsapp = whatsapp ?? '';
      return;
    }

    if ((_loadedWhatsapp == null || _loadedWhatsapp!.isEmpty) &&
        (whatsapp != null && whatsapp.isNotEmpty)) {
      if (_whatsappController.text.trim().isEmpty) {
        _whatsappController.text = whatsapp;
      }
      _loadedWhatsapp = whatsapp;
    }

    if (profile.fullName != _loadedFullName &&
        _nameController.text.trim() == (_loadedFullName ?? '')) {
      _nameController.text = profile.fullName;
      _loadedFullName = profile.fullName;
    }

    final serverCity = profile.city ?? '';
    if (serverCity != _loadedCity &&
        _cityController.text.trim() == (_loadedCity ?? '')) {
      _cityController.text = serverCity;
      _loadedCity = serverCity;
    }
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      setState(() => _isUploadingAvatar = true);

      final newUrl = await ref
          .read(authControllerProvider.notifier)
          .uploadAvatar(File(picked.path));

      if (mounted && newUrl != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto profil berhasil diperbarui.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunggah foto profil: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _deleteAvatar() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto Profil'),
        content: const Text('Apakah Anda yakin ingin menghapus foto profil?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textOnPrimary,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isUploadingAvatar = true);
      try {
        await ref.read(authControllerProvider.notifier).deleteAvatar();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto profil berhasil dihapus.'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menghapus foto profil: $e'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isUploadingAvatar = false);
        }
      }
    }
  }

  void _showAvatarOptionsSheet(UserProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusLg),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSizes.s16,
            horizontal: AppSizes.s8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSizes.s16),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
              ),
              const Text(
                'Ubah Foto Profil',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSizes.s12),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndUploadAvatar(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndUploadAvatar(ImageSource.camera);
                },
              ),
              if (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  title: const Text(
                    'Hapus Foto Profil',
                    style: TextStyle(color: AppColors.error),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _deleteAvatar();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProfile(UserProfile profile) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final name = _nameController.text.trim();
      final city = _cityController.text.trim();
      final wa = _whatsappController.text.trim();

      // 1. Perbarui profil di database
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(uid: profile.uid, fullName: name, city: city);

      // 2. Perbarui / hapus kontak WhatsApp
      await ref
          .read(profileControllerProvider.notifier)
          .saveWhatsappNumber(uid: profile.uid, rawPhone: wa);

      _loadedFullName = name;
      _loadedCity = city;
      _loadedWhatsapp = wa;

      // Invalidate provider untuk refresh data yang baru
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(sellerContactProvider(profile.uid));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil berhasil diperbarui.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e is AppException ? e.message : e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan profil: $errorMsg'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.logoutConfirmTitle),
        content: const Text(AppStrings.logoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textOnPrimary,
            ),
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
      if (mounted) {
        context.go(AppRoutes.home);
      }
    }
  }

  Future<void> _confirmAndDeleteAccount() async {
    if (_isDeletingAccount) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DeleteAccountConfirmDialog(),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeletingAccount = true);
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun Anda berhasil dihapus secara permanen.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go(AppRoutes.login);
    } catch (e) {
      if (!mounted) return;
      final errorMsg = e is AppException ? e.message : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isDeletingAccount = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUser = ref.watch(authStateProvider).asData?.value;
    if (authUser == null) {
      return Scaffold(
        appBar: LoopinAppBar(title: const Text(AppStrings.profileTitle)),
        body: EmptyView(
          message:
              'Silakan masuk untuk mengelola profil dan nomor WhatsApp Anda.',
          buttonText: AppStrings.loginButton,
          onButtonPressed: () => context.push(AppRoutes.login),
        ),
      );
    }

    final profileAsync = ref.watch(currentUserProfileProvider);
    final contactAsync = ref.watch(sellerContactProvider(authUser.uid));

    return Scaffold(
      appBar: LoopinAppBar(
        title: const Text(AppStrings.profileTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: AppStrings.logout,
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: profileAsync.when(
        data: (profile) {
          if (profile == null) {
            return const LoadingView(message: 'Memuat profil...');
          }

          final whatsappNum = contactAsync.asData?.value?.whatsappNumber;
          _syncProfileControllers(profile, whatsappNum);

          return ResponsiveContainer(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.s16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Avatar dengan Support Foto Profil Supabase Storage
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _isUploadingAvatar
                                ? null
                                : () => _showAvatarOptionsSheet(profile),
                            child: Stack(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.primary,
                                  ),
                                  child: CircleAvatar(
                                    radius: 38,
                                    backgroundColor: AppColors.primarySoft,
                                    backgroundImage:
                                        (profile.avatarUrl != null &&
                                            profile.avatarUrl!.isNotEmpty)
                                        ? CachedNetworkImageProvider(
                                            profile.avatarUrl!,
                                          )
                                        : null,
                                    child:
                                        (profile.avatarUrl == null ||
                                            profile.avatarUrl!.isEmpty)
                                        ? Text(
                                            profile.fullName.isNotEmpty
                                                ? profile.fullName[0]
                                                      .toUpperCase()
                                                : 'U',
                                            style: const TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primaryDeep,
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                                if (_isUploadingAvatar)
                                  const Positioned.fill(
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primaryDeep,
                                        strokeWidth: 3,
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryDeep,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSizes.s10),
                          Text(
                            profile.email,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: AppSizes.s6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSizes.s10,
                              vertical: AppSizes.s4,
                            ),
                            decoration: BoxDecoration(
                              color: profile.isAdmin
                                  ? AppColors.tagAdmin.withValues(alpha: 0.12)
                                  : AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusFull,
                              ),
                            ),
                            child: Text(
                              profile.isAdmin ? 'ROLE: ADMIN' : 'ROLE: MEMBER',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                                color: profile.isAdmin
                                    ? AppColors.tagAdmin
                                    : AppColors.primaryDeep,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.s24),

                    // Formulir Profil
                    AppTextField(
                      controller: _nameController,
                      label: AppStrings.fullNameLabel,
                      hint: 'Masukkan nama lengkap',
                      validator: Validators.validateFullName,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppTextField(
                      controller: _whatsappController,
                      label: AppStrings.whatsappLabel,
                      hint: '08123456789 atau 628123456789',
                      helperText: 'Wajib diisi sebelum dapat menjual produk. Format internasional diawali kode negara 62.',
                      keyboardType: TextInputType.phone,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return null;
                        }
                        return Validators.validateWhatsApp(val);
                      },
                    ),
                    const SizedBox(height: AppSizes.s16),

                    AppTextField(
                      controller: _cityController,
                      label: AppStrings.cityLabel,
                      hint: 'Contoh: Jakarta Selatan, Bandung, Surabaya',
                      validator: (val) {
                        if (val != null &&
                            val.trim().length > AppConstants.maxCityLength) {
                          return 'Nama kota maksimal ${AppConstants.maxCityLength} karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.s24),

                    AppButton(
                      text: AppStrings.save,
                      isLoading: _isSaving,
                      onPressed: () => _saveProfile(profile),
                    ),

                    const SizedBox(height: AppSizes.s24),

                    _ProfileSectionCard(
                      title: 'Aktivitas Belanja',
                      children: [
                        _ProfileMenuTile(
                          icon: Icons.shopping_cart_outlined,
                          title: 'Keranjang Belanja',
                          subtitle: 'Produk yang siap di-checkout',
                          onTap: () => context.push(AppRoutes.cart),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.shopping_bag_outlined,
                          title: 'Pesanan Saya',
                          subtitle: 'Pantau pembayaran, pengiriman & komplain',
                          onTap: () => context.push(AppRoutes.myOrders),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.chat_bubble_outline,
                          title: 'Percakapan (Chat)',
                          subtitle: 'Komunikasi langsung pembeli & penjual',
                          badgeCount: ref.watch(unreadChatCountProvider),
                          onTap: () => context.push(AppRoutes.chatList),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.notifications_outlined,
                          title: 'Notifikasi',
                          subtitle: 'Pembaruan transaksi dan pesan masuk',
                          badgeCount: ref.watch(
                            unreadNotificationsCountProvider,
                          ),
                          onTap: () => context.push(AppRoutes.notifications),
                          showDivider: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.s16),

                    _ProfileSectionCard(
                      title: 'Mode Penjual',
                      children: [
                        _ProfileMenuTile(
                          icon: Icons.add_box_outlined,
                          title: 'Jual Pakaian',
                          subtitle: 'Unggah pakaian preloved untuk dijual',
                          onTap: () => context.push(AppRoutes.sell),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.inventory_2_outlined,
                          title: 'Produk Saya',
                          subtitle: 'Kelola daftar pakaian yang Anda jual',
                          onTap: () => context.push(AppRoutes.myProducts),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.store_mall_directory_outlined,
                          title: 'Profil Toko',
                          subtitle: 'Atur profil toko dan alamat pengiriman',
                          onTap: () => context.push(AppRoutes.sellerSetup),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.qr_code_2_outlined,
                          title: 'Metode Pembayaran Toko',
                          subtitle: 'Atur QRIS & rekening bank untuk pembeli',
                          onTap: () =>
                              context.push(AppRoutes.sellerPaymentMethods),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.fact_check_outlined,
                          title: 'Verifikasi Pembayaran',
                          subtitle: 'Cek & konfirmasi bukti transfer pembeli',
                          onTap: () => context.push(
                            AppRoutes.sellerPaymentVerifications,
                          ),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.storefront_outlined,
                          title: 'Pesanan Masuk',
                          subtitle: 'Kemas, isi nomor resi, dan kirim barang',
                          onTap: () => context.push(AppRoutes.sellerOrders),
                          showDivider: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.s16),

                    _ProfileSectionCard(
                      title: 'Privasi & Keamanan',
                      children: [
                        Consumer(
                          builder: (context, ref, _) {
                            final blockedCount = ref.watch(
                              blockedUsersProvider.select(
                                (list) => list.length,
                              ),
                            );
                            return _ProfileMenuTile(
                              icon: Icons.person_off_outlined,
                              title: 'Penjual yang Diblokir',
                              subtitle: blockedCount == 0
                                  ? 'Tidak ada penjual yang diblokir'
                                  : '$blockedCount penjual disembunyikan dari katalog',
                              onTap: () =>
                                  context.push(AppRoutes.blockedSellers),
                            );
                          },
                        ),
                        _ProfileMenuTile(
                          icon: Icons.policy_outlined,
                          title: 'Kebijakan Privasi',
                          onTap: () => context.push(AppRoutes.privacyPolicy),
                        ),
                        _ProfileMenuTile(
                          icon: Icons.description_outlined,
                          title: 'Syarat & Ketentuan',
                          onTap: () => context.push(AppRoutes.termsOfService),
                          showDivider: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.s20),

                    Center(
                      child: TextButton.icon(
                        onPressed: _isDeletingAccount
                            ? null
                            : _confirmAndDeleteAccount,
                        icon: _isDeletingAccount
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.delete_forever,
                                color: AppColors.error,
                              ),
                        label: Text(
                          _isDeletingAccount
                              ? 'Menghapus Akun...'
                              : AppStrings.deleteAccount,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.s32),
                  ],
                ),
              ),
            ),
          );
        },
        loading: () => const LoadingView(message: 'Memuat profil...'),
        error: (err, stack) => ErrorView(
          message: 'Gagal memuat profil: $err',
          onRetry: () => ref.invalidate(currentUserProfileProvider),
        ),
      ),
    );
  }
}

class _DeleteAccountConfirmDialog extends StatefulWidget {
  const _DeleteAccountConfirmDialog();

  @override
  State<_DeleteAccountConfirmDialog> createState() =>
      _DeleteAccountConfirmDialogState();
}

class _DeleteAccountConfirmDialogState
    extends State<_DeleteAccountConfirmDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMatched = _controller.text.trim().toUpperCase() == 'HAPUS';
    return AlertDialog(
      title: const Text('Hapus Akun Permanen'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tindakan ini akan menghapus akun, profil, nomor WhatsApp, wishlist, listing produk, serta foto Anda secara permanen dan tidak dapat dibatalkan.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: AppSizes.s8),
            const Text(
              'Catatan transaksi yang sudah selesai/dibatalkan akan dipertahankan secara anonim. Akun tidak dapat dihapus jika masih ada pesanan yang menunggu konfirmasi.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSizes.s16),
            const Text(
              'Ketik HAPUS untuk mengonfirmasi:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSizes.s8),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                hintText: 'HAPUS',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(
          onPressed: isMatched ? () => Navigator.of(context).pop(true) : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.textOnPrimary,
          ),
          child: const Text('Hapus Permanen'),
        ),
      ],
    );
  }
}

class _ProfileSectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _ProfileSectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
        ),
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radius),
            side: const BorderSide(color: AppColors.border, width: 1),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool showDivider;
  final int badgeCount;

  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.showDivider = true,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          dense: subtitle == null,
          leading: Icon(icon, color: AppColors.primaryDeep, size: 22),
          title: Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                )
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (badgeCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
          onTap: onTap,
        ),
        if (showDivider)
          const Divider(height: 1, indent: 52, color: AppColors.borderLight),
      ],
    );
  }
}
