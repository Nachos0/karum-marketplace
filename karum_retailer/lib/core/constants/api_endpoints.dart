import '../config/runtime_config.dart';

abstract final class ApiEndpoints {
  static final String _base = RuntimeConfig.apiBaseUrl;

  // ── Auth ──────────────────────────────────────────────────────
  static final sendOtp = '$_base/auth/send-otp';
  static final verifyOtp = '$_base/auth/verify-otp';

  // ── Retailer ──────────────────────────────────────────────────
  static final retailerMe = '$_base/retailers/me';
  static final retailerStats = '$_base/retailers/me/stats';
  static final retailerActiveOrder = '$_base/retailers/me/active-order';
  static final retailerPoints = '$_base/retailers/me/points';
  static final retailerCredit = '$_base/retailers/me/credit';
  static final retailerWallet = '$_base/retailers/me/wallet';
  static final retailerReferral = '$_base/retailers/me/referral';
  static final reorderSuggestions = '$_base/retailers/me/reorder-suggestions';
  static final retailerAddresses = '$_base/retailers/me/addresses';
  static String retailerAddress(String id) =>
      '$_base/retailers/me/addresses/$id';
  static String retailerAddressDefault(String id) =>
      '$_base/retailers/me/addresses/$id/default';
  static final supportTickets = '$_base/retailers/me/support/tickets';
  static String supportTicket(String id) =>
      '$_base/retailers/me/support/tickets/$id';
  static String supportTicketMessages(String id) =>
      '$_base/retailers/me/support/tickets/$id/messages';

  // ── Notifications ─────────────────────────────────────────────
  static final notifications = '$_base/notifications/me';
  static final notificationsCount = '$_base/notifications/me/count';
  static final notificationsReadAll = '$_base/notifications/me/read-all';
  static String notificationRead(int id) => '$_base/notifications/$id/read';

  // ── Products ──────────────────────────────────────────────────
  static final products = '$_base/products';
  static final categories = '$_base/products/categories';
  static final newProducts = '$_base/products/new';
  static final specials = '$_base/products/specials';
  static String product(String id) => '$_base/products/$id';

  // ── Merchants ─────────────────────────────────────────────────
  static final merchants = '$_base/merchants';
  static String merchant(String id) => '$_base/merchants/$id';
  static String merchantProducts(String id) => '$_base/merchants/$id/products';

  // ── Orders ────────────────────────────────────────────────────
  static final orders = '$_base/orders';
  static final myOrders = '$_base/orders/me';
  static final orderStats = '$_base/orders/me/stats';
  static final quickReorder = '$_base/orders/quick-reorder';
  static String orderDetail(String id) => '$_base/orders/$id';
  static String orderDispute(String id) => '$_base/orders/$id/dispute';

  // ── Promotions ────────────────────────────────────────────────
  static final activePromotions = '$_base/promotions/active';

  // ── Favorites ─────────────────────────────────────────────────
  static final favorites = '$_base/favorites';
  static String unfavorite(String productId) => '$_base/favorites/$productId';

  // ── Saved lists ───────────────────────────────────────────────
  static final savedLists = '$_base/saved-lists';

  // ── Search ────────────────────────────────────────────────────
  static final search = '$_base/search';
  static final searchTrending = '$_base/search/trending';

  // ── Home ──────────────────────────────────────────────────────
  static final home = '$_base/home';
  static final iraqLocations = '$_base/locations/iraq';
}
