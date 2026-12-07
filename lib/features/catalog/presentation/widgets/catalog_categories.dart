import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../models/category.dart';

class CatalogCategories extends StatelessWidget {
  const CatalogCategories({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  bool _isAll(String? id) => id == null || id == 'all' || id == 'semua';

  @override
  Widget build(BuildContext context) {
    final entries = [
      (id: 'all', slug: 'all', label: AppStrings.allCategories),
      for (final category in categories)
        if (!_isAll(category.id))
          (id: category.id, slug: category.slug, label: category.name),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
        final columns = switch (constraints.maxWidth) {
          >= 720 => 6,
          < 290 => 2,
          _ => largeText ? 2 : 3,
        };
        const gap = 8.0;
        final tileWidth =
            ((constraints.maxWidth - gap * (columns - 1)) / columns)
                .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final entry in entries)
              SizedBox(
                width: tileWidth,
                child: _CategoryTile(
                  slug: entry.slug,
                  label: entry.label,
                  selected: entry.id == 'all'
                      ? _isAll(selectedId)
                      : selectedId == entry.id,
                  onTap: () =>
                      onSelected(selectedId == entry.id ? 'all' : entry.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.slug,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String slug;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (slug) {
      'all' => (Icons.grid_view_rounded, const Color(0xFFFFE5ED)),
      'sepatu' => (Icons.directions_walk, const Color(0xFFEDF5D9)),
      'tas' => (Icons.shopping_bag_outlined, const Color(0xFFE4F4FC)),
      'aksesori' ||
      'aksesoris' => (Icons.watch_outlined, const Color(0xFFF5E8FA)),
      'lainnya' => (Icons.category_outlined, const Color(0xFFF9E9E1)),
      'bawahan' ||
      'outerwear' => (Icons.checkroom_outlined, const Color(0xFFE4F4FC)),
      _ => (Icons.checkroom_outlined, const Color(0xFFFFF2C8)),
    };
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? AppColors.primaryDeep : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 19, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
