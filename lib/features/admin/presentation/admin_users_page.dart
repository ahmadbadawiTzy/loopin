import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/admin_provider.dart';
import 'widgets/admin_ui_components.dart';

class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});

  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all'; // 'all', 'active', 'suspended'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleUserStatus(
    BuildContext context,
    UserProfile targetUser,
    String currentAdminId,
  ) async {
    if (targetUser.uid == currentAdminId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Anda tidak dapat menonaktifkan akun admin Anda sendiri.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (targetUser.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat menonaktifkan akun sesama admin.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final willSuspend = targetUser.isActive;
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(willSuspend ? 'Tangguhkan Pengguna' : 'Aktifkan Pengguna'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                willSuspend
                    ? 'Pengguna "${targetUser.fullName}" tidak akan dapat menjual pakaian atau menghubungi penjual.'
                    : 'Pengguna "${targetUser.fullName}" akan dipulihkan hak aksesnya.',
                style: const TextStyle(fontSize: 13),
              ),
              if (willSuspend) ...[
                const SizedBox(height: AppSizes.s12),
                TextFormField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Alasan Penangguhan (Wajib)',
                  ),
                  maxLines: 2,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Alasan wajib diisi.';
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (willSuspend && !formKey.currentState!.validate()) {
                return;
              }
              Navigator.of(context).pop(true);
            },
            style: FilledButton.styleFrom(
              backgroundColor: willSuspend
                  ? AppColors.error
                  : AppColors.success,
              foregroundColor: Colors.white,
            ),
            child: Text(willSuspend ? 'Tangguhkan' : 'Aktifkan'),
          ),
        ],
      ),
    );

    final reason = reasonController.text.trim();
    Future.delayed(const Duration(milliseconds: 350), reasonController.dispose);

    if (confirmed == true) {
      await ref
          .read(adminControllerProvider.notifier)
          .setUserStatus(
            userId: targetUser.uid,
            newStatus: willSuspend
                ? AppConstants.accountSuspended
                : AppConstants.accountActive,
            reason: reason.isEmpty ? null : reason,
            adminId: currentAdminId,
          );

      final actionState = ref.read(adminControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              actionState.hasError
                  ? actionState.error.toString()
                  : (willSuspend
                        ? 'Akun pengguna ditangguhkan.'
                        : 'Akun pengguna diaktifkan kembali.'),
            ),
            backgroundColor: actionState.hasError
                ? AppColors.error
                : AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<UserProfile> _filterUsers(List<UserProfile> users) {
    final q = _searchQuery.trim().toLowerCase();
    return users.where((u) {
      if (_statusFilter != 'all' && u.accountStatus != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          (u.city ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final currentAdminId =
        ref.watch(authStateProvider).asData?.value?.uid ?? '';

    return Column(
      children: [
        AdminFilterToolbar(
          searchController: _searchController,
          searchHint: 'Cari nama, email, atau kota pengguna...',
          onSearchChanged: (val) => setState(() => _searchQuery = val),
          onRefresh: () => ref.invalidate(adminUsersProvider),
          filters: [
            AdminFilterChip(
              label: 'Semua',
              selected: _statusFilter == 'all',
              onSelected: () => setState(() => _statusFilter = 'all'),
            ),
            AdminFilterChip(
              label: 'Aktif',
              selected: _statusFilter == AppConstants.accountActive,
              onSelected: () =>
                  setState(() => _statusFilter = AppConstants.accountActive),
            ),
            AdminFilterChip(
              label: 'Ditangguhkan',
              selected: _statusFilter == AppConstants.accountSuspended,
              onSelected: () =>
                  setState(() => _statusFilter = AppConstants.accountSuspended),
            ),
          ],
        ),
        Expanded(
          child: usersAsync.when(
            data: (users) {
              final filtered = _filterUsers(users);
              if (filtered.isEmpty) {
                return const EmptyView(
                  message: 'Tidak ada pengguna yang cocok dengan filter ini.',
                  icon: Icons.people_outline,
                );
              }

              return RefreshIndicator(
                color: AppColors.tagAdmin,
                onRefresh: () async => ref.invalidate(adminUsersProvider),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 780) {
                      return _buildDesktopTable(
                        context,
                        filtered,
                        currentAdminId,
                      );
                    }
                    return _buildMobileList(context, filtered, currentAdminId);
                  },
                ),
              );
            },
            loading: () =>
                const LoadingView(message: 'Memuat daftar pengguna...'),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(adminUsersProvider),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<UserProfile> users,
    String currentAdminId,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      child: AdminPanel(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowHeight: 44,
                dataRowMinHeight: 54,
                dataRowMaxHeight: 68,
                columnSpacing: 20,
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF7F8FA),
                ),
                columns: const [
                  DataColumn(
                    label: Text(
                      'Nama',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Email',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Kota',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Role',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Status',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Aksi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
                rows: users.map((user) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            if (user.isSuspended &&
                                user.statusReason != null &&
                                user.statusReason!.isNotEmpty)
                              Text(
                                user.statusReason!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.error,
                                ),
                              ),
                          ],
                        ),
                      ),
                      DataCell(
                        Text(
                          user.email,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      DataCell(
                        Text(
                          user.city?.isNotEmpty == true ? user.city! : '-',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      DataCell(
                        AppBadge(code: user.role, type: AppBadgeType.role),
                      ),
                      DataCell(
                        AdminStatusBadge(
                          label: user.isActive ? 'AKTIF' : 'DITANGGUHKAN',
                          color: user.isActive
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                      DataCell(
                        user.isAdmin
                            ? const Text(
                                '-',
                                style: TextStyle(color: AppColors.textMuted),
                              )
                            : OutlinedButton(
                                onPressed: () => _toggleUserStatus(
                                  context,
                                  user,
                                  currentAdminId,
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 32),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  foregroundColor: user.isActive
                                      ? AppColors.error
                                      : AppColors.success,
                                  side: BorderSide(
                                    color: user.isActive
                                        ? AppColors.error
                                        : AppColors.success,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: Text(
                                  user.isActive ? 'Tangguhkan' : 'Aktifkan',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    List<UserProfile> users,
    String currentAdminId,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: users.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final user = users[index];
        return AdminPanel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      user.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AppBadge(code: user.role, type: AppBadgeType.role),
                  const SizedBox(width: 6),
                  AdminStatusBadge(
                    label: user.isActive ? 'AKTIF' : 'DITANGGUHKAN',
                    color: user.isActive ? AppColors.success : AppColors.error,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                user.email,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              if (user.city != null && user.city!.isNotEmpty)
                Text(
                  'Kota: ${user.city}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              if (user.isSuspended &&
                  user.statusReason != null &&
                  user.statusReason!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Alasan: ${user.statusReason}',
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ],
              if (!user.isAdmin) ...[
                const Divider(height: 16, color: AppColors.borderLight),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: () =>
                        _toggleUserStatus(context, user, currentAdminId),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      foregroundColor: user.isActive
                          ? AppColors.error
                          : AppColors.success,
                      side: BorderSide(
                        color: user.isActive
                            ? AppColors.error
                            : AppColors.success,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: Text(
                      user.isActive ? 'Tangguhkan Akun' : 'Aktifkan Akun',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
