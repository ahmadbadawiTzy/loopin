import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/models/user_profile.dart';
import '../../../auth/providers/auth_provider.dart';

class _AdminNavItem {
  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _AdminNavItem({
    required this.route,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

const List<_AdminNavItem> _adminNavItems = [
  _AdminNavItem(
    route: AppRoutes.adminDashboard,
    label: 'Ringkasan',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  _AdminNavItem(
    route: AppRoutes.adminUsers,
    label: 'Pengguna',
    icon: Icons.people_outline,
    selectedIcon: Icons.people,
  ),
  _AdminNavItem(
    route: AppRoutes.adminProducts,
    label: 'Produk',
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
  ),
  _AdminNavItem(
    route: AppRoutes.adminOrders,
    label: 'Transaksi',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
  ),
  _AdminNavItem(
    route: AppRoutes.adminReports,
    label: 'Laporan & Sengketa',
    icon: Icons.flag_outlined,
    selectedIcon: Icons.flag,
  ),
  _AdminNavItem(
    route: AppRoutes.adminCategories,
    label: 'Kategori',
    icon: Icons.category_outlined,
    selectedIcon: Icons.category,
  ),
];

/// Shell navigasi khusus Admin yang terpisah total dari marketplace Customer.
/// Menggunakan Sidebar permanen pada desktop (>= 900dp), NavigationRail pada
/// tablet (600-899dp), serta Drawer pada mobile (< 600dp).
class AdminShell extends ConsumerWidget {
  final Widget child;
  final String currentLocation;

  const AdminShell({
    super.key,
    required this.child,
    required this.currentLocation,
  });

  int _selectedIndex() {
    if (currentLocation.startsWith(AppRoutes.adminDisputes)) {
      return 4;
    }
    for (var i = 0; i < _adminNavItems.length; i++) {
      if (currentLocation.startsWith(_adminNavItems[i].route)) {
        return i;
      }
    }
    return 0;
  }

  String _currentTitle(int index) {
    switch (_adminNavItems[index].route) {
      case AppRoutes.adminDashboard:
        return 'Ringkasan Operasional';
      case AppRoutes.adminUsers:
        return 'Manajemen Pengguna';
      case AppRoutes.adminProducts:
        return 'Moderasi Produk';
      case AppRoutes.adminOrders:
        return 'Manajemen Transaksi';
      case AppRoutes.adminReports:
        return 'Laporan & Sengketa';
      case AppRoutes.adminCategories:
        return 'Manajemen Kategori';
      default:
        return 'Panel Admin Loopin';
    }
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Panel Admin'),
        content: const Text(
          'Anda akan keluar dari sesi administrator saat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) {
        context.go(AppRoutes.login);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);

    return profileAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF7F8FA),
        body: LoadingView(message: 'Memverifikasi akses administrator...'),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: const Color(0xFFF7F8FA),
        body: ErrorView(
          message: 'Gagal memverifikasi profil admin: $err',
          onRetry: () => ref.invalidate(currentUserProfileProvider),
        ),
      ),
      data: (profile) {
        if (profile == null || !profile.isAdmin || !profile.isActive) {
          return Scaffold(
            backgroundColor: const Color(0xFFF7F8FA),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.s24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline,
                      size: 48,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: AppSizes.s12),
                    const Text(
                      'Akses Administrator Ditolak',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s8),
                    const Text(
                      'Halaman ini hanya tersedia untuk akun administrator aktif.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSizes.s16),
                    FilledButton(
                      onPressed: () => context.go(AppRoutes.home),
                      child: const Text('Kembali ke Beranda'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final selectedIndex = _selectedIndex();
        final pageTitle = _currentTitle(selectedIndex);

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= 900;
            final isTablet = width >= 600 && width < 900;

            if (isDesktop) {
              return Scaffold(
                backgroundColor: const Color(0xFFF7F8FA),
                body: Row(
                  children: [
                    _AdminSidebar(
                      selectedIndex: selectedIndex,
                      profile: profile,
                      onSelect: (route) => context.go(route),
                      onSignOut: () => _confirmSignOut(context, ref),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    Expanded(
                      child: Column(
                        children: [
                          _AdminTopBar(title: pageTitle, profile: profile),
                          Expanded(child: child),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            if (isTablet) {
              return Scaffold(
                backgroundColor: const Color(0xFFF7F8FA),
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: selectedIndex,
                      onDestinationSelected: (idx) =>
                          context.go(_adminNavItems[idx].route),
                      backgroundColor: AppColors.surface,
                      indicatorColor: AppColors.tagAdmin.withValues(
                        alpha: 0.14,
                      ),
                      selectedIconTheme: const IconThemeData(
                        color: AppColors.tagAdmin,
                      ),
                      selectedLabelTextStyle: const TextStyle(
                        color: AppColors.tagAdmin,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      labelType: NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.tagAdmin,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      trailing: Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: IconButton(
                              tooltip: 'Keluar',
                              icon: const Icon(
                                Icons.logout,
                                color: AppColors.error,
                              ),
                              onPressed: () => _confirmSignOut(context, ref),
                            ),
                          ),
                        ),
                      ),
                      destinations: _adminNavItems
                          .map(
                            (item) => NavigationRailDestination(
                              icon: Icon(item.icon),
                              selectedIcon: Icon(item.selectedIcon),
                              label: Text(item.label),
                            ),
                          )
                          .toList(),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    Expanded(
                      child: Column(
                        children: [
                          _AdminTopBar(title: pageTitle, profile: profile),
                          Expanded(child: child),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            // Mobile (< 600dp): AppBar operasional + Drawer sidebar (tanpa bottomNavigationBar)
            return Scaffold(
              backgroundColor: const Color(0xFFF7F8FA),
              appBar: AppBar(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
                elevation: 0,
                scrolledUnderElevation: 0.5,
                titleSpacing: 0,
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tagAdmin.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'ADMIN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.tagAdmin,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pageTitle,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Keluar',
                    icon: const Icon(Icons.logout, size: 20),
                    onPressed: () => _confirmSignOut(context, ref),
                  ),
                ],
              ),
              drawer: Drawer(
                backgroundColor: AppColors.surface,
                child: _AdminSidebar(
                  selectedIndex: selectedIndex,
                  profile: profile,
                  isDrawer: true,
                  onSelect: (route) {
                    Navigator.of(context).pop();
                    context.go(route);
                  },
                  onSignOut: () {
                    Navigator.of(context).pop();
                    _confirmSignOut(context, ref);
                  },
                ),
              ),
              body: child,
            );
          },
        );
      },
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final int selectedIndex;
  final UserProfile profile;
  final ValueChanged<String> onSelect;
  final VoidCallback onSignOut;
  final bool isDrawer;

  const _AdminSidebar({
    required this.selectedIndex,
    required this.profile,
    required this.onSelect,
    required this.onSignOut,
    this.isDrawer = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: SizedBox(
        width: isDrawer ? double.infinity : 248,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Workspace Admin
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.tagAdmin,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Loopin Console',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Operasional & Moderasi',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 8),

              // Menu Navigasi
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  itemCount: _adminNavItems.length,
                  itemBuilder: (context, index) {
                    final item = _adminNavItems[index];
                    final selected = index == selectedIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        selected: selected,
                        selectedTileColor: AppColors.tagAdmin.withValues(
                          alpha: 0.1,
                        ),
                        leading: Icon(
                          selected ? item.selectedIcon : item.icon,
                          size: 20,
                          color: selected
                              ? AppColors.tagAdmin
                              : AppColors.textSecondary,
                        ),
                        title: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? AppColors.tagAdmin
                                : AppColors.textPrimary,
                          ),
                        ),
                        onTap: () => onSelect(item.route),
                      ),
                    );
                  },
                ),
              ),

              // Footer Info Admin & Logout
              const Divider(height: 1, color: AppColors.border),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.tagAdmin.withValues(
                            alpha: 0.14,
                          ),
                          child: Text(
                            profile.fullName.isNotEmpty
                                ? profile.fullName[0].toUpperCase()
                                : 'A',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.tagAdmin,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                profile.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: onSignOut,
                      icon: const Icon(Icons.logout, size: 16),
                      label: const Text('Keluar Sesi'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.border),
                        minimumSize: const Size.fromHeight(38),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminTopBar extends StatelessWidget {
  final String title;
  final UserProfile profile;

  const _AdminTopBar({required this.title, required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.tagAdmin.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'ADMIN • ${profile.fullName}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.tagAdmin,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
