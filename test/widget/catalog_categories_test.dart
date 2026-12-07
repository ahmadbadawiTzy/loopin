import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/catalog/models/category.dart';
import 'package:loopin/features/catalog/presentation/widgets/catalog_categories.dart';

void main() {
  testWidgets('one Semua control and the original category identifiers', (
    tester,
  ) async {
    Category category(String id, String name) => Category(
      id: id,
      name: name,
      slug: id,
      sortOrder: 0,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final selections = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogCategories(
            categories: [
              category('semua', 'Semua'),
              category('atasan', 'Atasan'),
            ],
            selectedId: 'semua',
            onSelected: selections.add,
          ),
        ),
      ),
    );
    expect(find.text('Semua'), findsOneWidget);
    await tester.tap(find.text('Atasan'));
    await tester.tap(find.text('Semua'));
    expect(selections, ['atasan', 'all']);
  });
}
