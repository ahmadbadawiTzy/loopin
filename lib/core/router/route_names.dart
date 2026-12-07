/// Nama rute terpusat
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String home = '/';
  static const String explore = '/explore';
  static const String wishlist = '/wishlist';
  static const String sell = '/sell';
  static const String myProducts = '/my-products';
  static const String profile = '/profile';
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String productDetail = '/product/:id';
  static const String productEdit = '/product/:id/edit';
  static const String report = '/report';
  static const String blockedSellers = '/blocked-sellers';
  static const String privacyPolicy = '/legal/privacy';
  static const String termsOfService = '/legal/terms';

  // Order & Transaction Routes
  static const String myOrders = '/orders';
  static const String sellerOrders = '/seller/orders';
  static const String orderDetail = '/orders/:id';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String payment = '/payment/:ref';

  // Chat & Notifications
  static const String chatList = '/chat';
  static const String chatRoom = '/chat/:id';
  static const String notifications = '/notifications';

  // Seller Mode Routes
  static const String sellerSetup = '/seller/setup';
  static const String sellerPaymentMethods = '/seller/payment-methods';
  static const String sellerPaymentVerifications =
      '/seller/payment-verifications';
  static const String sellerShipOrder = '/seller/orders/:id/ship';

  // Admin Routes
  static const String adminDashboard = '/admin/dashboard';
  static const String adminProducts = '/admin/products';
  static const String adminOrders = '/admin/orders';
  static const String adminDisputes = '/admin/disputes';
  static const String adminUsers = '/admin/users';
  static const String adminCategories = '/admin/categories';
  static const String adminReports = '/admin/reports';
}
