import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/models/user_profile.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/chat/data/chat_repository.dart';
import 'package:loopin/features/chat/presentation/chat_pages.dart';
import 'package:loopin/features/chat/presentation/notifications_page.dart';
import 'package:loopin/features/my_products/presentation/my_products_page.dart';
import 'package:loopin/features/order/models/order.dart';
import 'package:loopin/features/order/providers/order_provider.dart';
import 'package:loopin/features/product/providers/product_provider.dart';

void main() {
  final now = DateTime.now();

  testWidgets(
    'MyProductsPage displays synced Supabase transaction status and hides manual toggle during active order',
    (tester) async {
      final productWaiting = Product(
        id: 'prod-wait',
        sellerId: 'seller-1',
        sellerName: 'Penjual',
        categoryId: 'atasan',
        categoryName: 'Atasan',
        title: 'Jaket Denim',
        searchKeywords: const ['jaket'],
        description: 'Jaket denim kondisi bagus',
        price: 120000,
        size: 'm',
        condition: 'good',
        status: 'sold',
        moderationStatus: 'approved',
        images: const [],
        createdAt: now,
        updatedAt: now,
      );

      final orderWaiting = Order(
        id: 'ord-wait',
        orderNumber: 'LPN-001',
        productId: 'prod-wait',
        buyerId: 'buyer-1',
        sellerId: 'seller-1',
        productTitle: 'Jaket Denim',
        productPrice: 120000,
        subtotal: 120000,
        totalAmount: 137500,
        paymentMethod: 'qris',
        shippingAddress: 'Jl. Merdeka',
        status: 'waiting_confirmation',
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'seller-1', email: 'seller@loopin.id'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(
                UserProfile(
                  uid: 'seller-1',
                  fullName: 'Penjual',
                  email: 'seller@loopin.id',
                  role: 'user',
                  accountStatus: 'active',
                  createdAt: now,
                  updatedAt: now,
                ),
              ),
            ),
            myProductsProvider.overrideWith((ref) async => [productWaiting]),
            sellerOrdersProvider.overrideWith((ref) async => [orderWaiting]),
          ],
          child: const MaterialApp(home: MyProductsPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran Masuk • Perlu Konfirmasi'), findsOneWidget);
      expect(find.text('Verifikasi Pembayaran'), findsOneWidget);
      expect(find.text('Tandai Tersedia'), findsNothing);
    },
  );

  testWidgets(
    'ChatListPage shows unread count badge and last message preview',
    (tester) async {
      final conv = ChatConversation(
        id: 'conv-1',
        productId: 'prod-1',
        buyerId: 'buyer-1',
        sellerId: 'seller-1',
        productTitle: 'Kemeja Linen',
        counterpartName: 'Budi Pembeli',
        lastMessageBody: 'Halo kak, barang masih ada?',
        unreadCount: 2,
        lastMessageAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'seller-1', email: 'seller@loopin.id'),
              ),
            ),
            conversationsProvider.overrideWith((ref) => Stream.value([conv])),
          ],
          child: const MaterialApp(home: ChatListPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Budi Pembeli'), findsOneWidget);
      expect(find.text('Halo kak, barang masih ada?'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    },
  );

  testWidgets('NotificationsPage shows mark-all-read and unread items', (
    tester,
  ) async {
    final notif = AppNotification(
      id: 'notif-1',
      type: 'waiting_confirmation',
      title: 'Bukti pembayaran masuk',
      body: 'Pembeli mengunggah bukti pembayaran.',
      referenceType: 'order',
      referenceId: 'ord-1',
      isRead: false,
      createdAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AppAuthUser(uid: 'seller-1', email: 'seller@loopin.id'),
            ),
          ),
          notificationsProvider.overrideWith((ref) => Stream.value([notif])),
        ],
        child: const MaterialApp(home: NotificationsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tandai Dibaca'), findsOneWidget);
    expect(find.text('Bukti pembayaran masuk'), findsOneWidget);
  });
}
