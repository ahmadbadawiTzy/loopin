import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/chat_repository.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  IconData _iconForType(String type) {
    switch (type) {
      case 'chat_message':
        return Icons.chat_bubble_outline;
      case 'new_order':
        return Icons.shopping_bag_outlined;
      case 'waiting_confirmation':
        return Icons.receipt_long_outlined;
      case 'payment_verified':
        return Icons.verified_outlined;
      case 'payment_rejected':
      case 'order_cancelled':
        return Icons.cancel_outlined;
      case 'order_completed':
        return Icons.check_circle_outline;
      case 'dispute_opened':
      case 'dispute_resolved':
        return Icons.gavel_outlined;
      default:
        return Icons.local_shipping_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifAsync = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final user = ref.watch(authStateProvider).asData?.value;

    return Scaffold(
      appBar: LoopinAppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (unreadCount > 0 && user != null)
            TextButton(
              onPressed: () => ref
                  .read(chatRepositoryProvider)
                  .markAllNotificationsRead(user.uid),
              child: const Text('Tandai Dibaca'),
            ),
        ],
      ),
      body: ResponsiveContainer(
        child: notifAsync.when(
          loading: () => const LoadingView(message: 'Memuat notifikasi...'),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(notificationsProvider),
          ),
          data: (list) {
            if (list.isEmpty) {
              return const EmptyView(
                message: 'Belum ada notifikasi baru.',
                icon: Icons.notifications_none,
              );
            }
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(notificationsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSizes.s12),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final n = list[idx];
                  return Material(
                    color: n.isRead ? AppColors.surface : AppColors.primarySoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: ListTile(
                      leading: Icon(
                        _iconForType(n.type),
                        color: AppColors.primaryDeep,
                      ),
                      title: Text(
                        n.title,
                        style: TextStyle(
                          fontWeight: n.isRead
                              ? FontWeight.w500
                              : FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(n.body),
                      trailing: n.isRead
                          ? null
                          : Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryDeep,
                                shape: BoxShape.circle,
                              ),
                            ),
                      onTap: () async {
                        if (!n.isRead) {
                          await ref
                              .read(chatRepositoryProvider)
                              .markNotificationRead(n.id);
                        }
                        if (!context.mounted) return;
                        if (n.referenceType == 'order' &&
                            n.referenceId != null) {
                          await context.push('/orders/${n.referenceId}');
                        } else if (n.referenceType == 'conversation' &&
                            n.referenceId != null) {
                          await context.push('/chat/${n.referenceId}');
                        }
                      },
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
