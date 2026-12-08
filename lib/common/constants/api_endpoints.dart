class ApiEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: "https://jefry-acmal-sisabijak.pws.cs.ui.ac.id",
  );
  // Gunakan --dart-define=API_BASE_URL=http://10.0.2.2:8000 (Android Emulator)
  // atau --dart-define=API_BASE_URL=http://127.0.0.1:8000 (Chrome/Windows)

  // Auth
  static const String login = "$baseUrl/login/";
  static const String register = "$baseUrl/register/";
  static const String logout = "$baseUrl/logout/";
  static const String accountProfile = "$baseUrl/account-profile/";

  // Catalog (api django rest framework)
  static const String catalogJson = "$baseUrl/catalog/json/";
  static const String catalogProducts = "$baseUrl/api/v1/catalog/products/";
  static String catalogProductDetail(String productId) =>
      "$baseUrl/api/v1/catalog/products/$productId/";
  static String catalogReviews(String productId) =>
      "$baseUrl/api/v1/catalog/products/$productId/reviews/";
  static String catalogReviewDetail(int reviewId) =>
      "$baseUrl/api/v1/catalog/reviews/$reviewId/";

  // Merchant
  static const String merchantProductsList =
      "$baseUrl/api/v1/merchant/products/";
  static const String merchantProductCreate =
      "$baseUrl/api/v1/merchant/products/create/";
  static String merchantProductDetail(String productId) =>
      "$baseUrl/api/v1/merchant/products/$productId/";
  static String merchantProductUpdate(String productId) =>
      "$baseUrl/api/v1/merchant/products/$productId/edit/";
  static String merchantProductDelete(String productId) =>
      "$baseUrl/api/v1/merchant/products/$productId/delete/";

  // Orders
  static const String myOrders = "$baseUrl/orders/my-orders/";
  static const String merchantOrders = "$baseUrl/orders/merchant/";
  static const String orderCheckout = "$baseUrl/api/v1/orders/checkout/";
  static String orderPayment(int orderId) =>
      "$baseUrl/api/v1/orders/payment/$orderId/";
  static String orderPaymentStatus(int orderId) =>
      "$baseUrl/api/v1/orders/payment/$orderId/status/";
  static const String orderSimulatorBayar =
      "$baseUrl/api/v1/orders/simulator-bayar/";
  static const String orderMerchant = "$baseUrl/api/v1/orders/merchant/";
  static const String orderMerchantValidate =
      "$baseUrl/api/v1/orders/merchant/validate/";
  static const String orderMerchantWithdraw =
      "$baseUrl/api/v1/orders/merchant/withdraw/";

  // Profile
  static const String profile = "$baseUrl/profile/";
  static const String consumerEditProfile = "$baseUrl/consumer/edit-profile/";
  static const String consumerOrders = "$baseUrl/consumer/orders/";

  // Maps
  static const String maps = "$baseUrl/maps/";

  // Landing Page & Base Platform (DRF)
  static const String landingV1 = "$baseUrl/api/v1/landing/";
  static const String landing = "$baseUrl/landing/";
  static const String landingDailyDealsV1 =
      "$baseUrl/api/v1/landing/daily-deals/";
  static const String landingDailyDeals = "$baseUrl/landing/daily-deals/";

  // Merchant Location Integrator (DRF)
  static const String merchantLocationsV1 =
      "$baseUrl/api/v1/merchants/locations/";
  static const String merchantLocations = "$baseUrl/api/merchants/locations/";
  static const String merchantLocationsDrf = "$baseUrl/merchants/locations/";
  static String merchantLocationDetailV1(String idMerchant) =>
      "$baseUrl/api/v1/merchants/locations/$idMerchant/";
  static String merchantLocationDetail(String idMerchant) =>
      "$baseUrl/merchants/locations/$idMerchant/";
}
