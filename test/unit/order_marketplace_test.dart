import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/constants/app_constants.dart';
import 'package:loopin/core/utils/whatsapp_helper.dart';
import 'package:loopin/features/order/models/order.dart';

void main() {
  group('Order Domain Model Tests', () {
    test(
      'Order correctly parses from map and sets simplified status getters',
      () {
        final now = DateTime.now();
        final map = {
          'id': 'ord-123',
          'order_number': 'LPN-20261207-ABC1',
          'product_id': 'prod-999',
          'buyer_id': 'buyer-uid',
          'seller_id': 'seller-uid',
          'product_title': 'Blouse Pink Vintage',
          'product_price': 85000,
          'product_image_url': 'https://example.com/img.jpg',
          'quantity': 1,
          'subtotal': 85000,
          'shipping_cost': 15000,
          'service_fee': 0,
          'total_amount': 100000,
          'payment_method': 'qris',
          'shipping_address': 'Jl. Riau No. 10, Bandung',
          'notes': 'Titip di pos satpam',
          'status': AppConstants.orderWaitingPayment,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
        };

        final order = Order.fromMap('ord-123', map);

        expect(order.id, 'ord-123');
        expect(order.orderNumber, 'LPN-20261207-ABC1');
        expect(order.productPrice, 85000);
        expect(order.totalAmount, 100000);
        expect(order.isWaitingPayment, isTrue);
        expect(order.isWaitingConfirmation, isFalse);
        expect(order.isProcessing, isFalse);
        expect(order.isShipped, isFalse);
        expect(order.isCompleted, isFalse);
        expect(order.isCancelled, isFalse);
        expect(order.isDisputed, isFalse);
      },
    );

    test('Order status getters cover all 7 simplified transaction states', () {
      final now = DateTime.now();
      Order makeOrder(String status) => Order(
        id: 'ord-$status',
        orderNumber: 'LPN-$status',
        productId: 'p1',
        buyerId: 'b1',
        sellerId: 's1',
        productTitle: 'Cardigan Rajut',
        productPrice: 120000,
        subtotal: 120000,
        totalAmount: 135000,
        shippingAddress: 'Jakarta Barat',
        status: status,
        createdAt: now,
        updatedAt: now,
      );

      expect(
        makeOrder(AppConstants.orderWaitingPayment).isWaitingPayment,
        isTrue,
      );
      expect(
        makeOrder(AppConstants.orderWaitingConfirmation).isWaitingConfirmation,
        isTrue,
      );
      expect(makeOrder(AppConstants.orderProcessing).isProcessing, isTrue);
      expect(makeOrder(AppConstants.orderShipped).isShipped, isTrue);
      expect(makeOrder(AppConstants.orderCompleted).isCompleted, isTrue);
      expect(makeOrder(AppConstants.orderCancelled).isCancelled, isTrue);
      expect(makeOrder(AppConstants.orderDisputed).isDisputed, isTrue);
    });
  });

  group('WhatsApp Helper Tests', () {
    test('buildUri generates proper wa.me link for seller/contact', () {
      final orderNumber = 'LPN-20261207-7F3A';
      final message =
          'Halo, saya ingin bertanya mengenai pesanan #$orderNumber.';

      final uri = WhatsAppHelper.buildUri(
        normalizedPhone: '6281234567890',
        message: message,
      );

      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(uri.queryParameters['text'], message);
      expect(uri.queryParameters['text'], contains(orderNumber));
    });
  });
}
