import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/app_button.dart';
import '../../providers/catalog_provider.dart';

class FilterBottomSheet extends ConsumerStatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late String? _selectedCategory;
  late List<String> _selectedSizes;
  late TextEditingController _minPriceController;
  late TextEditingController _maxPriceController;
  late String _sortBy;

  @override
  void initState() {
    super.initState();
    final filter = ref.read(catalogFilterProvider);
    _selectedCategory = filter.categoryId;
    _selectedSizes = List<String>.from(filter.sizes);
    _minPriceController = TextEditingController(
      text: filter.minPrice != null ? filter.minPrice.toString() : '',
    );
    _maxPriceController = TextEditingController(
      text: filter.maxPrice != null ? filter.maxPrice.toString() : '',
    );
    _sortBy = filter.sortBy;
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusLg),
        ),
        border: Border(
          top: BorderSide(
            color: AppColors.borderDark,
            width: AppSizes.borderThick,
          ),
        ),
      ),
      padding: EdgeInsets.only(
        top: AppSizes.s16,
        left: AppSizes.s16,
        right: AppSizes.s16,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSizes.s16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Bottom Sheet
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  AppStrings.filterAndSort,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: AppSizes.s12),

            // 1. Kategori
            const Text(
              AppStrings.filterCategory,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSizes.s8),
            categoriesAsync.when(
              data: (categories) => Wrap(
                spacing: AppSizes.s8,
                runSpacing: AppSizes.s8,
                children: [
                  ChoiceChip(
                    label: const Text(AppStrings.allCategories),
                    selected:
                        _selectedCategory == null || _selectedCategory == 'all',
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = 'all';
                      });
                    },
                  ),
                  ...categories.map((cat) {
                    final isSelected = _selectedCategory == cat.id;
                    return ChoiceChip(
                      label: Text(cat.name),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedCategory = selected ? cat.id : 'all';
                        });
                      },
                    );
                  }),
                ],
              ),
              loading: () => const SizedBox(
                height: 36,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (_, _) => const Text('Gagal memuat kategori'),
            ),
            const SizedBox(height: AppSizes.s16),

            // 2. Ukuran Pakaian
            const Text(
              AppStrings.filterSize,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSizes.s8),
            Wrap(
              spacing: AppSizes.s6,
              runSpacing: AppSizes.s6,
              children: AppConstants.sizes.map((size) {
                final isSelected = _selectedSizes.contains(size);
                return FilterChip(
                  label: Text(size.toUpperCase()),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedSizes.add(size);
                      } else {
                        _selectedSizes.remove(size);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSizes.s16),

            // 3. Rentang Harga
            const Text(
              AppStrings.filterPrice,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSizes.s8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      hintText: AppStrings.minPrice,
                      prefixText: 'Rp ',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.s12),
                const Text('-'),
                const SizedBox(width: AppSizes.s12),
                Expanded(
                  child: TextField(
                    controller: _maxPriceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      hintText: AppStrings.maxPrice,
                      prefixText: 'Rp ',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.s16),

            // 4. Pengurutan
            const Text(
              'Urutkan Berdasarkan',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSizes.s8),
            Wrap(
              spacing: AppSizes.s8,
              children: [
                ChoiceChip(
                  label: const Text(AppStrings.sortLatest),
                  selected: _sortBy == 'latest',
                  onSelected: (_) => setState(() => _sortBy = 'latest'),
                ),
                ChoiceChip(
                  label: const Text(AppStrings.sortPriceLow),
                  selected: _sortBy == 'price_asc',
                  onSelected: (_) => setState(() => _sortBy = 'price_asc'),
                ),
                ChoiceChip(
                  label: const Text(AppStrings.sortPriceHigh),
                  selected: _sortBy == 'price_desc',
                  onSelected: (_) => setState(() => _sortBy = 'price_desc'),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.s24),

            // Tombol Reset & Terapkan
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    text: AppStrings.reset,
                    variant: AppButtonVariant.outline,
                    onPressed: () {
                      ref.read(catalogFilterProvider.notifier).reset();
                      Navigator.of(context).pop();
                    },
                  ),
                ),
                const SizedBox(width: AppSizes.s12),
                Expanded(
                  child: AppButton(
                    text: AppStrings.apply,
                    variant: AppButtonVariant.primary,
                    onPressed: () {
                      final minPrice = int.tryParse(
                        _minPriceController.text.replaceAll(RegExp(r'\D'), ''),
                      );
                      final maxPrice = int.tryParse(
                        _maxPriceController.text.replaceAll(RegExp(r'\D'), ''),
                      );

                      final notifier = ref.read(catalogFilterProvider.notifier);
                      notifier.setCategory(
                        _selectedCategory == 'all' ? null : _selectedCategory,
                      );
                      notifier.setPriceRange(minPrice, maxPrice);
                      notifier.setSortBy(_sortBy);

                      notifier.setSizes(_selectedSizes);

                      ref.invalidate(catalogProductsProvider);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
