import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/catalog/presentation/widgets/catalog_hero.dart';

void main() {
  for (final (width, scale) in [(320.0, 1.6), (390.0, 1.0), (920.0, 1.0)]) {
    testWidgets('hero fits at width $width and text scale $scale', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 800),
              textScaler: TextScaler.linear(scale),
            ),
            child: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: CatalogHero(onExplore: () => opened = true),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      if (width == 390) {
        expect(
          tester.getSize(find.byType(CatalogHero)).height,
          inInclusiveRange(175, 205),
        );
      }
      expect(find.text('Jelajahi produk'), findsOneWidget);
      await tester.tap(find.text('Jelajahi produk'));
      expect(opened, isTrue);
    });
  }
}
