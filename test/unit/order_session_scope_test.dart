import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/order/data/order_repository.dart';
import 'package:loopin/features/order/models/order.dart';
import 'package:loopin/features/order/providers/order_provider.dart';

class _OrderRepository extends Fake implements OrderRepository {
  int detailReads = 0;

  @override
  Future<Order?> getOrderDetail(String orderId) async {
    detailReads++;
    return null;
  }
}

void main() {
  test('order detail reloads when the signed-in actor changes', () async {
    const seller = AppAuthUser(uid: 'seller', email: 'seller@example.test');
    const buyer = AppAuthUser(uid: 'buyer', email: 'buyer@example.test');
    final session = StreamController<AppAuthUser?>();
    addTearDown(session.close);
    final repository = _OrderRepository();
    final container = ProviderContainer.test(
      overrides: [
        authStateProvider.overrideWith((_) async* {
          yield seller;
          yield* session.stream;
        }),
        orderRepositoryProvider.overrideWithValue(repository),
      ],
    );
    final detail = orderDetailProvider('order-id');
    final authSubscription = container.listen(authStateProvider, (_, _) {});
    addTearDown(authSubscription.close);
    await container.read(authStateProvider.future);
    final detailSubscription = container.listen(detail, (_, _) {});
    addTearDown(detailSubscription.close);
    await container.read(detail.future);
    expect(repository.detailReads, 1);

    session.add(null);
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    await container.read(detail.future);
    expect(repository.detailReads, 1);

    session.add(buyer);
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    await container.read(detail.future);
    expect(repository.detailReads, 2);
  });
}
