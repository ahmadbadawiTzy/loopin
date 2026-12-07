import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/report/data/blocked_users_store.dart';
import 'package:loopin/features/report/presentation/blocked_sellers_page.dart';
import 'package:loopin/features/report/providers/blocked_users_provider.dart';

class _ControllableBlockedUsersStore extends BlockedUsersStore {
  _ControllableBlockedUsersStore({
    List<BlockedSeller> initial = const [],
    this.unblockCompleter,
    this.failUnblock = false,
  }) : _items = List<BlockedSeller>.from(initial);

  final List<BlockedSeller> _items;
  Completer<void>? unblockCompleter;
  bool failUnblock;
  int unblockCalls = 0;

  @override
  Future<List<BlockedSeller>> load(String? uid) async => List.of(_items);

  @override
  Future<List<BlockedSeller>> unblockSeller(
    String? uid,
    String sellerId,
  ) async {
    unblockCalls++;
    if (unblockCompleter != null) {
      await unblockCompleter!.future;
    }
    if (failUnblock) {
      throw Exception('unblock failed');
    }
    _items.removeWhere((e) => e.sellerId == sellerId);
    return List.of(_items);
  }
}

Widget _wrapWithScope(BlockedUsersStore store, {ThemeData? theme}) {
  return ProviderScope(
    overrides: [
      blockedUsersStoreProvider.overrideWithValue(store),
      authStateProvider.overrideWith(
        (ref) =>
            Stream.value(const AppAuthUser(uid: 'u1', email: 'u1@test.com')),
      ),
    ],
    child: MaterialApp(
      theme: theme ?? ThemeData.light(useMaterial3: true),
      home: const BlockedSellersPage(),
    ),
  );
}

void main() {
  testWidgets('BlockedSellersPage renders M3 Expressive empty state', (
    tester,
  ) async {
    final store = _ControllableBlockedUsersStore();
    await tester.pumpWidget(_wrapWithScope(store));
    await tester.pumpAndSettle();

    expect(find.text('Kontrol Konten Penjual'), findsOneWidget);
    expect(find.text('Belum Ada Penjual yang Diblokir'), findsOneWidget);
    expect(find.byIcon(Icons.verified_user_rounded), findsOneWidget);
  });

  testWidgets(
    'BlockedSellersPage shows seller card, confirms unblock, shows loading, and handles success',
    (tester) async {
      final completer = Completer<void>();
      final store = _ControllableBlockedUsersStore(
        initial: [
          BlockedSeller(
            sellerId: 'seller-1',
            sellerName: 'Butik Preloved Ayu',
            blockedAt: DateTime(2026, 12, 1),
          ),
        ],
        unblockCompleter: completer,
      );

      await tester.pumpWidget(_wrapWithScope(store));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Penjual'), findsOneWidget);
      expect(find.text('1 Diblokir'), findsOneWidget);
      expect(find.text('Butik Preloved Ayu'), findsOneWidget);
      expect(find.text('BP'), findsOneWidget);
      expect(find.text('Diblokir'), findsOneWidget);

      await tester.tap(find.text('Buka Blokir'));
      await tester.pumpAndSettle();

      expect(find.text('Buka Blokir Penjual?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Buka Blokir'),
        ),
      );
      await tester.pump();

      expect(find.text('Membuka...'), findsOneWidget);
      expect(store.unblockCalls, 1);

      completer.complete();
      await tester.pumpAndSettle();

      expect(
        find.text('Blokir untuk Butik Preloved Ayu telah dibuka.'),
        findsOneWidget,
      );
      expect(find.text('Belum Ada Penjual yang Diblokir'), findsOneWidget);
    },
  );

  testWidgets('BlockedSellersPage shows error snackbar when unblock fails', (
    tester,
  ) async {
    final store = _ControllableBlockedUsersStore(
      initial: [
        BlockedSeller(
          sellerId: 'seller-2',
          sellerName: 'Toko Vintage',
          blockedAt: DateTime(2026, 12, 1),
        ),
      ],
      failUnblock: true,
    );

    await tester.pumpWidget(_wrapWithScope(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka Blokir'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Buka Blokir'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal membuka blokir penjual. Silakan coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Toko Vintage'), findsOneWidget);
  });

  testWidgets(
    'BlockedSellersPage fits narrow 320dp screen and dark mode without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = _ControllableBlockedUsersStore(
        initial: [
          BlockedSeller(
            sellerId: 'seller-3',
            sellerName: 'Toko Baju Preloved Sangat Panjang Namanya',
            blockedAt: DateTime(2026, 12, 1),
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapWithScope(store, theme: ThemeData.dark(useMaterial3: true)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Toko Baju Preloved Sangat Panjang Namanya'),
        findsOneWidget,
      );
      expect(find.text('Buka Blokir'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
