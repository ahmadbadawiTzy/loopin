import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/order_repository.dart';
import '../models/order.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return SupabaseOrderRepository();
});

final buyerOrdersProvider = FutureProvider.autoDispose<List<Order>>((
  ref,
) async {
  final userId = ref.watch(
    authStateProvider.select((state) => state.asData?.value?.uid),
  );
  if (userId == null) return const [];
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getMyBuyerOrders();
});

final sellerOrdersProvider = FutureProvider.autoDispose<List<Order>>((
  ref,
) async {
  final userId = ref.watch(
    authStateProvider.select((state) => state.asData?.value?.uid),
  );
  if (userId == null) return const [];
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getMySellerOrders();
});

final orderDetailProvider = FutureProvider.autoDispose.family<Order?, String>((
  ref,
  orderId,
) async {
  final userId = ref.watch(
    authStateProvider.select((state) => state.asData?.value?.uid),
  );
  if (userId == null) return null;
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getOrderDetail(orderId);
});
