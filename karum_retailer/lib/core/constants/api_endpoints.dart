abstract final class ApiEndpoints {
  static const _base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:5092/api',
  );

  // ── Auth ──────────────────────────────────────────────────────
  static const sendOtp    = '$_base/auth/send-otp';
  static const verifyOtp  = '$_base/auth/verify-otp';

  // ── Retailer ──────────────────────────────────────────────────
  static const retailerMe          = '$_base/retailers/me';
  static const retailerStats       = '$_base/retailers/me/stats';
  static const retailerActiveOrder = '$_base/retailers/me/active-order';
  static const retailerPoints      = '$_base/retailers/me/points';
  static const retailerCredit      = '$_base/retailers/me/credit';
  static const retailerWallet      = '$_base/retailers/me/wallet';
  static const retailerReferral    = '$_base/retailers/me/referral';
  static const reorderSuggestions  = '$_base/retailers/me/reorder-suggestions';
  static const retailerAddresses   = '$_base/retailers/me/addresses';
  static String retailerAddress(String id) => '$_base/retailers/me/addresses/$id';
  static String retailerAddressDefault(String id) => '$_base/retailers/me/addresses/$id/default';
  static const supportTickets      = '$_base/retailers/me/support/tickets';
  static String supportTicket(String id) => '$_base/retailers/me/support/tickets/$id';
  static String supportTicketMessages(String id) => '$_base/retailers/me/support/tickets/$id/messages';

  // ── Notifications ─────────────────────────────────────────────
  static const notifications       = '$_base/notifications/me';
  static const notificationsCount  = '$_base/notifications/me/count';
  static const notificationsReadAll = '$_base/notifications/me/read-all';
  static String notificationRead(int id) => '$_base/notifications/$id/read';

  // ── Products ──────────────────────────────────────────────────
  static const products      = '$_base/products';
  static const categories    = '$_base/products/categories';
  static const newProducts   = '$_base/products/new';
  static const specials      = '$_base/products/specials';
  static String product(String id) => '$_base/products/$id';

  // ── Merchants ─────────────────────────────────────────────────
  static const merchants     = '$_base/merchants';
  static String merchant(String id)         => '$_base/merchants/$id';
  static String merchantProducts(String id) => '$_base/merchants/$id/products';

  // ── Orders ────────────────────────────────────────────────────
  static const orders        = '$_base/orders';
  static const myOrders      = '$_base/orders/me';
  static const orderStats    = '$_base/orders/me/stats';
  static const quickReorder  = '$_base/orders/quick-reorder';
  static String orderDetail(String id)  => '$_base/orders/$id';
  static String orderDispute(String id) => '$_base/orders/$id/dispute';

  // ── Promotions ────────────────────────────────────────────────
  static const activePromotions = '$_base/promotions/active';

  // ── Favorites ─────────────────────────────────────────────────
  static const favorites     = '$_base/favorites';
  static String unfavorite(String productId) => '$_base/favorites/$productId';

  // ── Saved lists ───────────────────────────────────────────────
  static const savedLists    = '$_base/saved-lists';

  // ── Search ────────────────────────────────────────────────────
  static const search        = '$_base/search';
  static const searchTrending = '$_base/search/trending';

  // ── Home ──────────────────────────────────────────────────────
  static const home          = '$_base/home';
  static const iraqLocations = '$_base/locations/iraq';
}
