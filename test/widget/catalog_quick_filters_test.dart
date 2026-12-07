import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/constants/app_colors.dart';
import 'package:loopin/core/theme/app_theme.dart';
import 'package:loopin/features/catalog/presentation/widgets/catalog_quick_filters.dart';
import 'package:loopin/features/catalog/providers/catalog_provider.dart';

void main() {
  testWidgets('active filters use charcoal and keep filter state and reset', (
    tester,
  ) async {
    final providers = ProviderContainer();
    addTearDown(providers.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: providers,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: CatalogQuickFilters()),
        ),
      ),
    );

    final price = find.widgetWithText(FilterChip, 'Di bawah Rp100.000');
    await tester.tap(price);
    await tester.pumpAndSettle();
    expect(providers.read(catalogFilterProvider).maxPrice, 99999);
    expect(tester.widget<FilterChip>(price).selected, isTrue);
    expect(
      ChipTheme.of(tester.element(price)).color
          ?.resolve({WidgetState.selected}),
      AppColors.textPrimary,
    );

    await tester.tap(find.text('Semua produk'));
    await tester.pumpAndSettle();
    expect(providers.read(catalogFilterProvider).maxPrice, isNull);
  });
}
