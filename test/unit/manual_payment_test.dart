import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/constants/app_constants.dart';
import 'package:loopin/core/widgets/app_badge.dart';
import 'package:loopin/features/admin/models/admin_dispute.dart';
import 'package:loopin/features/order/models/order.dart';
import 'package:loopin/features/order/models/payment_proof.dart';
import 'package:loopin/features/seller/models/seller_payment_method.dart';

void main() {
  group('Simplified Loopin Transaction Statuses (7 Core States)', () {
    test(
      'AppConstants exposes exactly the 7 simplified transaction statuses',
      () {
        expect(AppConstants.orderWaitingPayment, 'waiting_payment');
        expect(AppConstants.orderWaitingConfirmation, 'waiting_confirmation');
        expect(AppConstants.orderProcessing, 'processing');
        expect(AppConstants.orderShipped, 'shipped');
        expect(AppConstants.orderCompleted, 'completed');
        expect(AppConstants.orderCancelled, 'cancelled');
        expect(AppConstants.orderDisputed, 'disputed');
      },
    );

    test('SellerPaymentMethod supports QRIS and Bank Transfer snapshots', () {
      final qris = SellerPaymentMethod(
        id: 'pm-1',
        sellerId: 'seller-1',
        methodType: 'qris',
        methodName: 'QRIS Toko A',
        accountHolder: 'Toko A',
        qrisImagePath: 'seller-1/qris-1.jpg',
        instructions: 'Scan QRIS sesuai nominal',
        isActive: true,
        sortOrder: 0,
        createdAt: DateTime(2026, 12, 7),
      );

      final snapshot = qris.toSnapshotMap();
      expect(snapshot['method_type'], 'qris');
      expect(snapshot['method_name'], 'QRIS Toko A');
      expect(snapshot['qris_image_path'], 'seller-1/qris-1.jpg');

      final bank = SellerPaymentMethod.fromMap({
        'id': 'pm-2',
        'seller_id': 'seller-1',
        'method_type': 'bank_transfer',
        'method_name': 'Transfer BCA',
        'bank_name': 'BCA',
        'account_number': '1234567890',
        'account_holder': 'Ahmad',
        'instructions': 'Transfer tepat sesuai total',
        'is_active': true,
        'sort_order': 1,
        'created_at': '2026-12-07T00:00:00.000Z',
      });

      expect(bank.isBankTransfer, isTrue);
      expect(bank.bankName, 'BCA');
      expect(bank.accountNumber, '1234567890');
    });

    test('PaymentProof parses submitted, verified, and rejected states', () {
      final proof = PaymentProof.fromMap({
        'id': 'proof-1',
        'payment_id': 'pay-1',
        'order_id': 'ord-1',
        'buyer_id': 'buyer-1',
        'seller_id': 'seller-1',
        'proof_image_path': 'buyer-1/ord-1/proof.jpg',
        'paid_amount': 115000,
        'paid_at': '2026-12-07T01:00:00.000Z',
        'notes': 'Sudah transfer via BCA',
        'status': 'rejected',
        'rejection_reason': 'Dana belum masuk ke mutasi rekening',
        'created_at': '2026-12-07T01:05:00.000Z',
      });

      expect(proof.isRejected, isTrue);
      expect(proof.paidAmount, 115000);
      expect(proof.rejectionReason, 'Dana belum masuk ke mutasi rekening');
    });

    test('Order exposes simplified status getters & payment snapshot', () {
      final order = Order.fromMap('ord-1', {
        'id': 'ord-1',
        'order_number': 'LPN-1001',
        'product_id': 'prod-1',
        'buyer_id': 'buyer-1',
        'seller_id': 'seller-1',
        'product_title': 'Jaket Vintage',
        'product_price': 100000,
        'quantity': 1,
        'subtotal': 100000,
        'total_amount': 115000,
        'payment_method': 'bank_transfer',
        'payment_method_id': 'pm-2',
        'payment_method_snapshot': {
          'method_type': 'bank_transfer',
          'method_name': 'Transfer BCA',
          'bank_name': 'BCA',
          'account_number': '1234567890',
          'account_holder': 'Ahmad',
        },
        'status': 'waiting_confirmation',
        'created_at': '2026-12-07T01:00:00.000Z',
        'updated_at': '2026-12-07T01:00:00.000Z',
      });

      expect(order.isWaitingConfirmation, isTrue);
      expect(order.paymentMethodId, 'pm-2');
      expect(order.paymentMethodSnapshot?['bank_name'], 'BCA');
    });
  });

  group('AppBadge Simplified Transaction Labels', () {
    testWidgets('renders clear Indonesian labels for all 7 core statuses', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppBadge(code: 'waiting_payment', type: AppBadgeType.order),
                AppBadge(
                  code: 'waiting_confirmation',
                  type: AppBadgeType.order,
                ),
                AppBadge(code: 'processing', type: AppBadgeType.order),
                AppBadge(code: 'shipped', type: AppBadgeType.order),
                AppBadge(code: 'completed', type: AppBadgeType.order),
                AppBadge(code: 'cancelled', type: AppBadgeType.order),
                AppBadge(code: 'disputed', type: AppBadgeType.order),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
      expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
      expect(find.text('Diproses Penjual'), findsOneWidget);
      expect(find.text('Dikirim'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(find.text('Bermasalah'), findsOneWidget);
    });
  });

  group('Dispute Manual Refund Tracking', () {
    test(
      'AdminDispute tracks pending vs confirmed manual refund transfer proof',
      () {
        final pendingRefund = AdminDispute.fromMap({
          'id': 'disp-1',
          'order_id': 'ord-1',
          'category': 'Barang rusak',
          'description': 'Robek di bagian lengan',
          'status': 'resolved_refund',
          'admin_decision':
              'Transaksi dibatalkan, penjual wajib kembalikan dana.',
          'manual_refund_status': 'pending',
          'created_at': '2026-12-07T02:00:00.000Z',
          'orders': {
            'order_number': 'LPN-1001',
            'product_title': 'Jaket Vintage',
            'total_amount': 115000,
          },
        });

        expect(pendingRefund.isOpen, isFalse);
        expect(pendingRefund.isCancelledDecision, isTrue);
        expect(pendingRefund.needsManualRefund, isTrue);
        expect(pendingRefund.isManualRefundConfirmed, isFalse);

        final confirmedRefund = AdminDispute.fromMap({
          'id': 'disp-2',
          'order_id': 'ord-2',
          'category': 'Barang tidak sesuai pesanan',
          'description': 'Ukuran tidak cocok',
          'status': 'resolved_cancelled',
          'admin_decision': 'Dibatalkan oleh admin.',
          'manual_refund_status': 'confirmed',
          'manual_refund_proof_path': 'seller-1/ord-2/refund_123.jpg',
          'manual_refund_note': 'Sudah transfer balik ke BCA pembeli',
          'manual_refund_confirmed_at': '2026-12-07T02:30:00.000Z',
          'created_at': '2026-12-07T02:00:00.000Z',
        });

        expect(confirmedRefund.isCancelledDecision, isTrue);
        expect(confirmedRefund.needsManualRefund, isFalse);
        expect(confirmedRefund.isManualRefundConfirmed, isTrue);
        expect(
          confirmedRefund.manualRefundNote,
          'Sudah transfer balik ke BCA pembeli',
        );
      },
    );
  });
}
