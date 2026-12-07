import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_strings.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/chat/data/chat_repository.dart';
import 'features/order/providers/order_provider.dart';
import 'features/product/providers/product_provider.dart';

/// Root widget aplikasi Loopin
class LoopinApp extends ConsumerStatefulWidget {
  const LoopinApp({super.key});

  @override
  ConsumerState<LoopinApp> createState() => _LoopinAppState();
}

class _LoopinAppState extends ConsumerState<LoopinApp> {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  final Set<String> _seenNotificationIds = <String>{};
  bool _initialized = false;
  String? _lastUserId;

  void _handleNotifications(List<AppNotification> notifications) {
    if (!_initialized) {
      _seenNotificationIds.addAll(notifications.map((n) => n.id));
      _initialized = true;
      return;
    }

    for (final n in notifications) {
      if (_seenNotificationIds.contains(n.id)) continue;
      _seenNotificationIds.add(n.id);
      if (n.isRead) continue;

      if (n.referenceType == 'order') {
        ref.invalidate(buyerOrdersProvider);
        ref.invalidate(sellerOrdersProvider);
        ref.invalidate(myProductsProvider);
        if (n.referenceId != null) {
          ref.invalidate(orderDetailProvider(n.referenceId!));
        }
      }

      final messenger = _scaffoldMessengerKey.currentState;
      if (messenger == null) continue;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryDeep,
            duration: const Duration(seconds: 5),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  n.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
            action: (n.referenceType != null && n.referenceId != null)
                ? SnackBarAction(
                    label: 'Lihat',
                    textColor: AppColors.primarySoft,
                    onPressed: () {
                      ref
                          .read(chatRepositoryProvider)
                          .markNotificationRead(n.id);
                      final router = ref.read(routerProvider);
                      if (n.referenceType == 'order') {
                        router.push('/orders/${n.referenceId}');
                      } else if (n.referenceType == 'conversation') {
                        router.push('/chat/${n.referenceId}');
                      }
                    },
                  )
                : null,
          ),
        );
      break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    ref.listen(authStateProvider, (_, next) {
      final uid = next.asData?.value?.uid;
      if (uid != _lastUserId) {
        _lastUserId = uid;
        _initialized = false;
        _seenNotificationIds.clear();
      }
    });

    ref.listen<AsyncValue<List<AppNotification>>>(notificationsProvider, (
      _,
      next,
    ) {
      final list = next.asData?.value;
      if (list != null) {
        _handleNotifications(list);
      }
    });

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
