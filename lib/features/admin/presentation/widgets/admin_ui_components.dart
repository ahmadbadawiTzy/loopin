import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Kontainer datar berdensitas tinggi khusus dashboard operasional Admin.
class AdminPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AdminPanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Toolbar pencarian, filter chip/dropdown, dan tombol refresh/aksi untuk halaman Admin.
class AdminFilterToolbar extends StatelessWidget {
  final TextEditingController? searchController;
  final String searchHint;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onRefresh;
  final List<Widget> filters;
  final Widget? trailingAction;

  const AdminFilterToolbar({
    super.key,
    this.searchController,
    this.searchHint = 'Cari...',
    this.onSearchChanged,
    this.onRefresh,
    this.filters = const [],
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;

          final searchField = searchController != null
              ? SizedBox(
                  height: 40,
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    style: const TextStyle(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: searchHint,
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: searchController!.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () {
                                searchController!.clear();
                                onSearchChanged?.call('');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF7F8FA),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.tagAdmin,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                )
              : null;

          final filterRow = filters.isNotEmpty
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < filters.length; i++) ...[
                        filters[i],
                        if (i < filters.length - 1) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                )
              : null;

          final actions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onRefresh != null)
                IconButton(
                  tooltip: 'Muat ulang data',
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: onRefresh,
                ),
              if (trailingAction != null) ...[
                const SizedBox(width: 6),
                trailingAction!,
              ],
            ],
          );

          if (isWide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (searchField != null)
                      SizedBox(width: 320, child: searchField),
                    if (searchField != null && filterRow != null)
                      const SizedBox(width: 12),
                    if (filterRow != null) Expanded(child: filterRow),
                    if (filterRow == null) const Spacer(),
                    const SizedBox(width: 8),
                    actions,
                  ],
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (searchField != null ||
                  trailingAction != null ||
                  onRefresh != null)
                Row(
                  children: [
                    if (searchField != null) Expanded(child: searchField),
                    if (searchField == null) const Spacer(),
                    const SizedBox(width: 8),
                    actions,
                  ],
                ),
              if (filterRow != null) ...[const SizedBox(height: 10), filterRow],
            ],
          );
        },
      ),
    );
  }
}

/// Chip filter ringkas untuk toolbar Admin.
class AdminFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const AdminFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: AppColors.tagAdmin,
      backgroundColor: const Color(0xFFF7F8FA),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? Colors.white : AppColors.textPrimary,
      ),
      side: BorderSide(color: selected ? AppColors.tagAdmin : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
  }
}

/// Badge status padat untuk tabel/daftar Admin.
class AdminStatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const AdminStatusBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
