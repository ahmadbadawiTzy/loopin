import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/admin/data/admin_repository.dart';
import 'package:loopin/features/chat/data/chat_repository.dart';
import 'package:loopin/features/order/data/order_repository.dart';
import 'package:loopin/features/seller/data/seller_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'buyer and seller complete a real manual order with private evidence',
    () async {
      final api = Uri.parse(Platform.environment['LOOPIN_TEST_SUPABASE_URL']!);
      expect(api.host, '127.0.0.1');
      final publicKey = Platform.environment['LOOPIN_TEST_PUBLISHABLE_KEY']!;
      final serviceKey = Platform.environment['LOOPIN_TEST_SERVICE_KEY']!;
      final seed = SupabaseClient(api.toString(), serviceKey);
      addTearDown(seed.dispose);
      final run = DateTime.now().microsecondsSinceEpoch;
      const password = 'Loopin-local-test-31!';

      Future<SupabaseClient> createActor(
        String name, {
        String role = 'user',
      }) async {
        final client = SupabaseClient(
          api.toString(),
          publicKey,
          authOptions: const AuthClientOptions(
            authFlowType: AuthFlowType.implicit,
          ),
        );
        addTearDown(client.dispose);
        final auth = await client.auth.signUp(
          email: '$name-$run@example.test',
          password: password,
        );
        await seed.from('profiles').insert({
          'id': auth.user!.id,
          'role': role,
          'account_status': 'active',
          'full_name': name,
        });
        return client;
      }

      final buyer = await createActor('buyer');
      final seller = await createActor('seller');
      final outsider = await createActor('other-seller');
      final admin = await createActor('admin', role: 'admin');
      final sellerId = seller.auth.currentUser!.id;
      final product = await seed
          .from('products')
          .insert({
            'seller_id': sellerId,
            'title': 'Produk integrasi',
            'price': 50000,
            'moderation_status': 'pending',
          })
          .select('id')
          .single();
      final productId = product['id'] as String;
      await SupabaseAdminRepository(supabase: admin).moderateProduct(
        productId: productId,
        newModerationStatus: 'approved',
        reason: null,
        adminId: admin.auth.currentUser!.id,
      );
      await SellerRepository(supabase: seller).savePaymentMethod(
        sellerId: sellerId,
        methodType: 'bank_transfer',
        methodName: 'Transfer uji',
        bankName: 'Bank uji',
        accountNumber: '12345',
        accountHolder: 'Penjual uji',
      );

      final buyerChatRepo = ChatAndNotificationRepository(supabase: buyer);
      final sellerChatRepo = ChatAndNotificationRepository(supabase: seller);
      final outsiderChatRepo = ChatAndNotificationRepository(
        supabase: outsider,
      );
      final buyerId = buyer.auth.currentUser!.id;

      // Two-way chat + unread count + chat notification
      final convId = await buyerChatRepo.getOrCreateConversation(
        productId: productId,
        buyerId: buyerId,
        sellerId: sellerId,
      );
      await buyerChatRepo.sendMessage(
        conversationId: convId,
        senderId: buyerId,
        body: 'Halo kak, masih tersedia?',
      );
      final sellerConvs = await sellerChatRepo.getConversations(sellerId);
      expect(sellerConvs, hasLength(1));
      expect(sellerConvs.first.unreadCount, 1);
      expect(sellerConvs.first.lastMessageBody, 'Halo kak, masih tersedia?');
      expect(
        await outsiderChatRepo.getConversations(outsider.auth.currentUser!.id),
        isEmpty,
      );

      await sellerChatRepo.markConversationRead(convId, sellerId);
      final afterRead = await sellerChatRepo.getConversations(sellerId);
      expect(afterRead.first.unreadCount, 0);

      await sellerChatRepo.sendMessage(
        conversationId: convId,
        senderId: sellerId,
        body: 'Masih ada kak, silakan checkout!',
      );
      final buyerConvs = await buyerChatRepo.getConversations(buyerId);
      expect(buyerConvs.first.unreadCount, 1);

      final buyerRepo = SupabaseOrderRepository(supabase: buyer);
      final sellerRepo = SupabaseOrderRepository(supabase: seller);
      final outsiderRepo = SupabaseOrderRepository(supabase: outsider);
      final checkout = await buyerRepo.checkoutItems(
        productIds: [productId],
        recipientName: 'Pembeli uji',
        recipientPhone: '081234567890',
        shippingAddress: 'Alamat sintetis',
        courier: 'JNE',
        paymentMethod: 'bank_transfer',
        idempotencyKey: 'checkout-$run',
      );
      final payment = (await buyerRepo.getPaymentByReference(
        checkout.externalReference,
      ))!;
      final orderId = payment['order_id'] as String;
      expect(
        (await buyerRepo.getOrderDetail(orderId))?.status,
        'waiting_payment',
      );
      expect(await outsiderRepo.getOrderDetail(orderId), isNull);

      final tempDir = await Directory.systemTemp.createTemp('loopin-evidence-');
      addTearDown(() => tempDir.delete(recursive: true));
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEUlEQVR4nGP4oFCAFTEMLQkAovNgAdt99jYAAAAASUVORK5CYII=',
      );
      final image = await File('${tempDir.path}/proof.png').writeAsBytes(png);
      final proof = await buyerRepo.uploadPaymentProofFile(
        orderId: orderId,
        file: image,
      );
      await buyerRepo.submitPaymentProof(
        orderId: orderId,
        paymentMethodId: payment['payment_method_id'] as String?,
        proofImagePath: proof,
        paidAmount: checkout.amount,
        paidAt: DateTime.now(),
      );
      expect(
        (await sellerRepo.getOrderDetail(orderId))?.status,
        'waiting_confirmation',
      );
      expect(await outsiderRepo.getPaymentProofSignedUrl(proof), isNull);

      final url = (await sellerRepo.getPaymentProofSignedUrl(proof))!;
      final reader = HttpClient();
      addTearDown(() => reader.close(force: true));
      final download = await (await reader.getUrl(Uri.parse(url))).close();
      expect(download.statusCode, HttpStatus.ok);
      expect(
        await download.fold<List<int>>(
          [],
          (bytes, chunk) => bytes..addAll(chunk),
        ),
        png,
      );
      await sellerRepo.sellerVerifyPayment(orderId: orderId, approved: true);
      expect((await sellerRepo.getOrderDetail(orderId))?.status, 'processing');

      final shipmentImages = await Future.wait([
        for (final prefix in ['item', 'package', 'label'])
          sellerRepo.uploadEvidenceFile(
            orderId: orderId,
            file: image,
            prefix: prefix,
          ),
      ]);
      await sellerRepo.sellerSubmitShipment(
        orderId: orderId,
        courier: 'JNE',
        trackingNumber: 'JNE123456',
        prePackPath: shipmentImages[0],
        packedPath: shipmentImages[1],
        labelPath: shipmentImages[2],
      );
      expect((await buyerRepo.getOrderDetail(orderId))?.status, 'shipped');
      final shipment = await buyerRepo.getOrderShipment(orderId);
      expect(shipment?.trackingNumber, 'JNE123456');
      expect(shipment?.evidenceItems, hasLength(3));
      await buyerRepo.buyerConfirmDelivery(orderId);
      expect((await buyerRepo.getOrderDetail(orderId))?.status, 'completed');

      // Verify notifications generated for seller & buyer + markAllNotificationsRead
      final sellerNotifs = await sellerChatRepo.getNotifications(sellerId);
      final sellerTypes = sellerNotifs.map((n) => n.type).toSet();
      expect(
        sellerTypes,
        containsAll([
          'chat_message',
          'new_order',
          'waiting_confirmation',
          'order_completed',
        ]),
      );
      final buyerNotifs = await buyerChatRepo.getNotifications(buyerId);
      final buyerTypes = buyerNotifs.map((n) => n.type).toSet();
      expect(
        buyerTypes,
        containsAll(['chat_message', 'payment_verified', 'order_shipped']),
      );
      await sellerChatRepo.markAllNotificationsRead(sellerId);
      final afterMarkAll = await sellerChatRepo.getNotifications(sellerId);
      expect(afterMarkAll.every((n) => n.isRead), isTrue);
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
