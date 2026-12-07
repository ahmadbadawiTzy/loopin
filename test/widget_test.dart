import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/widgets/app_badge.dart';
import 'package:loopin/core/widgets/app_button.dart';
import 'package:loopin/core/widgets/state_views.dart';

void main() {
  group('Core Widgets Smoke Tests', () {
    testWidgets('AppButton renders text and triggers callback', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              text: 'Kirim Pesan',
              onPressed: () {
                tapped = true;
              },
            ),
          ),
        ),
      );

      expect(find.text('Kirim Pesan'), findsOneWidget);
      await tester.tap(find.text('Kirim Pesan'));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('AppBadge renders label correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppBadge(label: 'TERSEDIA')),
        ),
      );

      expect(find.text('TERSEDIA'), findsOneWidget);
    });

    testWidgets('EmptyView displays message and icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmptyView(
              message: 'Tidak ada produk ditemukan',
              icon: Icons.search_off,
            ),
          ),
        ),
      );

      expect(find.text('Tidak ada produk ditemukan'), findsOneWidget);
      expect(find.byIcon(Icons.search_off), findsOneWidget);
    });
  });
}
