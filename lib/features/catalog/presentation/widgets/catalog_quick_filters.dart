import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../providers/catalog_provider.dart';

class CatalogQuickFilters extends ConsumerWidget {
  const CatalogQuickFilters({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(catalogFilterProvider);
    final actions = ref.read(catalogFilterProvider.notifier);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: ChipTheme(
        data: Theme.of(context).chipTheme.copyWith(
          backgroundColor: AppColors.surface,
          selectedColor: AppColors.textPrimary,
          secondarySelectedColor: AppColors.textPrimary,
          color: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.textPrimary
                : AppColors.surface,
          ),
          showCheckmark: false,
          shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
          labelStyle: const TextStyle(
            fontSize: 12,
            color: AppColors.textPrimary,
          ),
        ),
        child: Row(
          spacing: 8,
          children: [
            ActionChip(
              label: const Text('Semua produk'),
              onPressed: actions.reset,
            ),
            ChoiceChip(
              label: const Text('Terbaru'),
              selected: filter.sortBy == 'latest',
              labelStyle: _labelStyle(filter.sortBy == 'latest'),
              onSelected: (_) => actions.setSortBy('latest'),
            ),
            FilterChip(
              label: const Text('Di bawah Rp100.000'),
              selected: filter.maxPrice == 99999,
              labelStyle: _labelStyle(filter.maxPrice == 99999),
              onSelected: (value) =>
                  actions.setPriceRange(null, value ? 99999 : null),
            ),
            FilterChip(
              label: const Text('Kondisi bagus'),
              selected: filter.goodCondition,
              labelStyle: _labelStyle(filter.goodCondition),
              onSelected: actions.setGoodCondition,
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _labelStyle(bool selected) => TextStyle(
    fontSize: 12,
    color: selected ? Colors.white : AppColors.textPrimary,
  );
}
