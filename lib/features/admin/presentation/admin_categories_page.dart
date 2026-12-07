import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../catalog/models/category.dart';
import '../providers/admin_provider.dart';
import 'widgets/admin_ui_components.dart';

class AdminCategoriesPage extends ConsumerStatefulWidget {
  const AdminCategoriesPage({super.key});

  @override
  ConsumerState<AdminCategoriesPage> createState() =>
      _AdminCategoriesPageState();
}

class _AdminCategoriesPageState extends ConsumerState<AdminCategoriesPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showCategoryDialog(
    BuildContext context, [
    Category? existing,
  ]) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final slugController = TextEditingController(text: existing?.slug ?? '');
    final sortController = TextEditingController(
      text: existing != null ? existing.sortOrder.toString() : '0',
    );
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? 'Tambah Kategori' : 'Edit Kategori'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama Kategori'),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Nama wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: slugController,
                decoration: const InputDecoration(
                  labelText: 'Slug (URL/ID)',
                  hintText: 'contoh: atasan-pria',
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Slug wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: sortController,
                decoration: const InputDecoration(labelText: 'Urutan Tampilan'),
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return null;
                  return int.tryParse(val.trim()) == null
                      ? 'Urutan harus berupa angka bulat'
                      : null;
                },
              ),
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
              if (!formKey.currentState!.validate()) return;
              Navigator.of(context).pop(true);
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.tagAdmin,
              foregroundColor: Colors.white,
            ),
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );

    final name = nameController.text.trim();
    final slug = slugController.text.trim().toLowerCase();
    final sortOrder = int.tryParse(sortController.text.trim()) ?? 0;
    Future.delayed(const Duration(milliseconds: 350), () {
      nameController.dispose();
      slugController.dispose();
      sortController.dispose();
    });

    if (confirmed == true) {
      if (existing == null) {
        final existingList =
            ref.read(adminCategoriesProvider).asData?.value ?? const [];
        final duplicate = existingList.any(
          (c) => c.id == slug || c.slug.toLowerCase() == slug,
        );
        if (duplicate) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('Slug "$slug" sudah digunakan kategori lain.'),
                  backgroundColor: AppColors.error,
                ),
              );
          }
          return;
        }
      }

      final adminUser = ref.read(authStateProvider).asData?.value;
      if (adminUser == null) return;

      final now = DateTime.now();
      final category = Category(
        id: existing?.id ?? slug,
        name: name,
        slug: slug,
        sortOrder: sortOrder,
        isActive: existing?.isActive ?? true,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );

      await ref
          .read(adminControllerProvider.notifier)
          .saveCategory(category: category, adminId: adminUser.uid);

      final actionState = ref.read(adminControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                actionState.hasError
                    ? actionState.error.toString()
                    : 'Kategori berhasil disimpan.',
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

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    Category cat,
    String adminId,
  ) async {
    if (adminId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text(
          'Hapus kategori "${cat.name}"? Kategori hanya dapat dihapus jika tidak ada produk yang menggunakannya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref
          .read(adminControllerProvider.notifier)
          .deleteCategory(categoryId: cat.id, adminId: adminId);

      final actionState = ref.read(adminControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                actionState.hasError
                    ? actionState.error.toString()
                    : 'Kategori "${cat.name}" berhasil dihapus.',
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

  Future<void> _toggleActive(Category cat, bool value, String adminId) async {
    await ref
        .read(adminControllerProvider.notifier)
        .toggleCategoryActive(
          categoryId: cat.id,
          isActive: value,
          adminId: adminId,
        );
    final actionState = ref.read(adminControllerProvider);
    if (actionState.hasError && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(actionState.error.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(adminCategoriesProvider);
    final adminUser = ref.watch(authStateProvider).asData?.value;

    return Column(
      children: [
        AdminFilterToolbar(
          searchController: _searchController,
          searchHint: 'Cari nama atau slug kategori...',
          onSearchChanged: (val) => setState(() => _searchQuery = val),
          onRefresh: () => ref.invalidate(adminCategoriesProvider),
          trailingAction: FilledButton.icon(
            onPressed: () => _showCategoryDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambah'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.tagAdmin,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        Expanded(
          child: categoriesAsync.when(
            data: (categories) {
              final q = _searchQuery.trim().toLowerCase();
              final filtered = q.isEmpty
                  ? categories
                  : categories
                        .where(
                          (c) =>
                              c.name.toLowerCase().contains(q) ||
                              c.slug.toLowerCase().contains(q),
                        )
                        .toList();

              if (filtered.isEmpty) {
                return EmptyView(
                  message: categories.isEmpty
                      ? 'Belum ada kategori.'
                      : 'Tidak ada kategori yang cocok.',
                  buttonText: categories.isEmpty
                      ? 'Tambah Kategori Pertama'
                      : null,
                  onButtonPressed: categories.isEmpty
                      ? () => _showCategoryDialog(context)
                      : null,
                );
              }

              return RefreshIndicator(
                color: AppColors.tagAdmin,
                onRefresh: () async => ref.invalidate(adminCategoriesProvider),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 720) {
                      return _buildDesktopTable(
                        context,
                        filtered,
                        adminUser?.uid ?? '',
                      );
                    }
                    return _buildMobileList(
                      context,
                      filtered,
                      adminUser?.uid ?? '',
                    );
                  },
                ),
              );
            },
            loading: () =>
                const LoadingView(message: 'Memuat data kategori...'),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(adminCategoriesProvider),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<Category> categories,
    String adminId,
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
                dataRowMinHeight: 52,
                dataRowMaxHeight: 60,
                columnSpacing: 20,
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF7F8FA),
                ),
                columns: const [
                  DataColumn(
                    label: Text(
                      'Urutan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Nama Kategori',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Slug',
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
                rows: categories.map((cat) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          cat.sortOrder.toString(),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(
                        Text(
                          cat.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          cat.slug,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      DataCell(
                        Switch(
                          value: cat.isActive,
                          activeTrackColor: AppColors.success,
                          onChanged: adminId.isEmpty
                              ? null
                              : (val) => _toggleActive(cat, val, adminId),
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _showCategoryDialog(context, cat),
                              icon: const Icon(Icons.edit_outlined, size: 15),
                              label: const Text(
                                'Edit',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                side: const BorderSide(color: AppColors.border),
                                foregroundColor: AppColors.textPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: adminId.isEmpty
                                  ? null
                                  : () => _confirmDeleteCategory(
                                      context,
                                      cat,
                                      adminId,
                                    ),
                              icon: const Icon(Icons.delete_outline, size: 15),
                              label: const Text(
                                'Hapus',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                side: const BorderSide(color: AppColors.error),
                                foregroundColor: AppColors.error,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ],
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
    List<Category> categories,
    String adminId,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final cat = categories[index];
        return AdminPanel(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 4,
            ),
            leading: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FA),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                cat.sortOrder.toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            title: Text(
              cat.name,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            subtitle: Text(
              'slug: ${cat.slug}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  value: cat.isActive,
                  activeTrackColor: AppColors.success,
                  onChanged: adminId.isEmpty
                      ? null
                      : (val) => _toggleActive(cat, val, adminId),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'Edit Kategori',
                  onPressed: () => _showCategoryDialog(context, cat),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: AppColors.error,
                  ),
                  tooltip: 'Hapus Kategori',
                  onPressed: adminId.isEmpty
                      ? null
                      : () => _confirmDeleteCategory(context, cat, adminId),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
