import '../../features/wishlist/wishlist_widgets.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../widgets/main_shell.dart';
import 'route_names.dart';
import '../../features/admin/presentation/admin_categories_page.dart';
import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/admin/presentation/admin_products_page.dart';
import '../../features/admin/presentation/admin_reports_page.dart';
import '../../features/admin/presentation/admin_transactions_pages.dart';
import '../../features/admin/presentation/admin_users_page.dart';
import '../../features/admin/presentation/widgets/admin_shell.dart';
import '../../features/auth/presentation/forgot_password_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/reset_password_page.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/cart/presentation/cart_page.dart';
import '../../features/catalog/models/product.dart';
import '../../features/catalog/presentation/explore_page.dart';
import '../../features/catalog/presentation/home_page.dart';
import '../../features/catalog/presentation/product_detail_page.dart';
import '../../features/chat/presentation/chat_pages.dart';
import '../../features/chat/presentation/notifications_page.dart';
import '../../features/legal/presentation/legal_page.dart';
import '../../features/my_products/presentation/my_products_page.dart';
import '../../features/order/presentation/checkout_page.dart';
import '../../features/order/presentation/my_orders_page.dart';
import '../../features/order/presentation/order_detail_page.dart';
import '../../features/order/presentation/payment_page.dart';
import '../../features/order/presentation/seller_shipment_page.dart';
import '../../features/product/presentation/add_product_page.dart';
import '../../features/product/presentation/edit_product_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/report/presentation/blocked_sellers_page.dart';
import '../../features/report/presentation/report_page.dart';
import '../../features/seller/presentation/seller_pages.dart';
import '../../features/seller/presentation/seller_payment_methods_page.dart';
import '../../features/seller/presentation/seller_payment_verifications_page.dart';
import '../../features/splash/presentation/splash_page.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(authStateProvider, (previous, next) => notifyListeners());
    _ref.listen(
      passwordRecoveryProvider,
      (previous, next) => notifyListeners(),
    );
    _ref.listen(
      currentUserProfileProvider,
      (previous, next) => notifyListeners(),
    );
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final userProfile = ref.read(currentUserProfileProvider);
      final isLoggedIn = authState.asData?.value != null;
      final profile = userProfile.asData?.value;
      final location = state.uri.path;

      final recovery = ref.read(passwordRecoveryProvider);
      final recoveryUser = recovery.asData?.value;
      if (recoveryUser != null) {
        if (authState.isLoading && !authState.hasValue) return null;
        if (authState.asData?.value?.uid == recoveryUser) {
          return location == AppRoutes.resetPassword
              ? null
              : AppRoutes.resetPassword;
        }
      }
      if (location == AppRoutes.resetPassword) {
        if (recovery.isLoading || authState.isLoading) return null;
        return AppRoutes.login;
      }

      if (location == AppRoutes.splash) {
        return null;
      }

      if (authState.isLoading && !authState.hasValue) {
        return null;
      }

      final isAuthRoute =
          location == AppRoutes.login || location == AppRoutes.forgotPassword;

      final isProtectedUserRoute =
          location == AppRoutes.wishlist ||
          location == AppRoutes.sell ||
          location == AppRoutes.myProducts ||
          location == AppRoutes.profile ||
          location == AppRoutes.cart ||
          location == AppRoutes.checkout ||
          location.startsWith('/payment') ||
          location.startsWith('/chat') ||
          location == AppRoutes.notifications ||
          location.endsWith('/edit') ||
          location == AppRoutes.report ||
          location == AppRoutes.blockedSellers ||
          location.startsWith('/orders') ||
          location.startsWith('/seller');

      final isCustomerMarketplaceRoute =
          location == AppRoutes.home ||
          location == AppRoutes.explore ||
          location == AppRoutes.wishlist ||
          location == AppRoutes.sell ||
          location == AppRoutes.myProducts ||
          location == AppRoutes.profile ||
          location == AppRoutes.cart ||
          location == AppRoutes.checkout ||
          location.startsWith('/payment') ||
          location.startsWith('/chat') ||
          location == AppRoutes.notifications ||
          location == AppRoutes.myOrders ||
          location == AppRoutes.report ||
          location == AppRoutes.blockedSellers ||
          location.endsWith('/edit') ||
          location.startsWith('/seller');

      final isAdminRoute = location.startsWith('/admin');

      // 1. Jika belum login dan mengakses rute terlindungi
      if (!isLoggedIn && (isProtectedUserRoute || isAdminRoute)) {
        return AppRoutes.login;
      }

      // 2. Jika sudah login dan mengakses login/forgot-password
      if (isLoggedIn && isAuthRoute) {
        if (profile == null) return null;
        return profile.isAdmin && profile.isActive
            ? AppRoutes.adminDashboard
            : AppRoutes.home;
      }

      // 3. Jika mengakses rute admin, verifikasi role
      if (isAdminRoute) {
        if (profile == null) {
          // Profile masih loading; AdminShell menampilkan loading guard
          return null;
        }
        if (!profile.isAdmin || !profile.isActive) {
          return AppRoutes.home;
        }
      }

      // 4. Jika admin aktif mengakses halaman marketplace Customer, arahkan ke Admin Dashboard
      if (isLoggedIn &&
          profile != null &&
          profile.isAdmin &&
          profile.isActive &&
          isCustomerMarketplaceRoute) {
        return AppRoutes.adminDashboard;
      }

      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          // Tab 0: Beranda
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          // Tab 1: Favorit
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.wishlist,
                builder: (context, state) => const WishlistPage(),
              ),
            ],
          ),
          // Tab 2: Pesanan
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.myOrders,
                builder: (context, state) => const MyOrdersPage(),
              ),
            ],
          ),
          // Tab 3: Profil
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),

      // Explore, Sell & My Products (dibuka dari Beranda / Profil)
      GoRoute(
        path: AppRoutes.explore,
        builder: (context, state) => const ExplorePage(),
      ),
      GoRoute(
        path: AppRoutes.sell,
        builder: (context, state) => const AddProductPage(),
      ),
      GoRoute(
        path: AppRoutes.myProducts,
        builder: (context, state) => const MyProductsPage(),
      ),

      // Splash Route
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),

      // Auth Routes
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),

      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => const ResetPasswordPage(),
      ),

      // Detail & Edit Product
      GoRoute(
        path: AppRoutes.productDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ProductDetailPage(productId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.productEdit,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return EditProductPage(productId: id);
        },
      ),

      // Seller Incoming Orders
      GoRoute(
        path: AppRoutes.sellerOrders,
        builder: (context, state) => const MyOrdersPage(isSellerView: true),
      ),
      GoRoute(
        path: AppRoutes.orderDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return OrderDetailPage(orderId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const CartPage(),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (context, state) {
          final extra = state.extra;
          final products = extra is List<Product> ? extra : const <Product>[];
          return CheckoutPage(products: products);
        },
      ),
      GoRoute(
        path: AppRoutes.payment,
        builder: (context, state) {
          final refId = state.pathParameters['ref']!;
          return PaymentPage(externalReference: refId);
        },
      ),

      // Chat & Notifications
      GoRoute(
        path: AppRoutes.chatList,
        builder: (context, state) => const ChatListPage(),
      ),
      GoRoute(
        path: AppRoutes.chatRoom,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ChatRoomPage(conversationId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsPage(),
      ),

      // Seller Mode Routes
      GoRoute(
        path: AppRoutes.sellerSetup,
        builder: (context, state) => const SellerSetupPage(),
      ),
      GoRoute(
        path: AppRoutes.sellerPaymentMethods,
        builder: (context, state) => const SellerPaymentMethodsPage(),
      ),
      GoRoute(
        path: AppRoutes.sellerPaymentVerifications,
        builder: (context, state) => const SellerPaymentVerificationsPage(),
      ),
      GoRoute(
        path: AppRoutes.sellerShipOrder,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return SellerShipmentPage(orderId: id);
        },
      ),

      // Report
      GoRoute(
        path: AppRoutes.report,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic>) {
            return ReportPage(
              targetType: (extra['targetType'] as String?) ?? 'product',
              productId: extra['productId'] as String?,
              reportedUserId: extra['reportedUserId'] as String?,
              targetLabel: (extra['targetLabel'] as String?) ?? '',
            );
          }
          return const Scaffold(
            body: Center(child: Text('Data target laporan tidak valid')),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.blockedSellers,
        builder: (context, state) => const BlockedSellersPage(),
      ),

      // Legal Routes
      GoRoute(
        path: AppRoutes.privacyPolicy,
        builder: (context, state) => const LegalPage(isPrivacyPolicy: true),
      ),
      GoRoute(
        path: AppRoutes.termsOfService,
        builder: (context, state) => const LegalPage(isPrivacyPolicy: false),
      ),

      // Admin Routes (ShellRoute terpisah dari Customer Marketplace)
      ShellRoute(
        builder: (context, state, child) {
          return AdminShell(currentLocation: state.uri.path, child: child);
        },
        routes: [
          GoRoute(
            path: AppRoutes.adminDashboard,
            builder: (context, state) => const AdminDashboardPage(),
          ),
          GoRoute(
            path: AppRoutes.adminProducts,
            builder: (context, state) => const AdminProductsPage(),
          ),
          GoRoute(
            path: AppRoutes.adminOrders,
            builder: (context, state) => const AdminOrdersPage(),
          ),
          GoRoute(
            path: AppRoutes.adminDisputes,
            builder: (context, state) =>
                const AdminReportsPage(initialTabIndex: 1),
          ),
          GoRoute(
            path: AppRoutes.adminUsers,
            builder: (context, state) => const AdminUsersPage(),
          ),
          GoRoute(
            path: AppRoutes.adminCategories,
            builder: (context, state) => const AdminCategoriesPage(),
          ),
          GoRoute(
            path: AppRoutes.adminReports,
            builder: (context, state) => AdminReportsPage(
              initialTabIndex: state.uri.queryParameters['tab'] == 'disputes'
                  ? 1
                  : 0,
            ),
          ),
        ],
      ),
    ],
  );
});
