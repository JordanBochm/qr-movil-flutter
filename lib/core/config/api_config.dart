class ApiConfig {
  // Base URL - Cambiar según el entorno
  // URL para servidor Laravel local (usa la IP de tu computadora en la red local)
  static const String BASE_URL = 'https://polytomous-abbigail-undecked.ngrok-free.dev/api/v1';

  // Endpoints - Device
  static const String REGISTER_DEVICE = '/mobile/register';
  static const String ASSOCIATE_ORDER = '/mobile/orders/associate';
  static const String GET_ORDERS = '/mobile/orders';
  static String GET_ORDER_DETAIL(int orderId) => '/mobile/orders/$orderId';
  static const String UPDATE_FCM_TOKEN = '/mobile/update-token';

  // Endpoints - Auth
  static const String AUTH_REGISTER = '/auth/register';
  static const String AUTH_LOGIN = '/auth/login';
  static const String AUTH_LOGIN_GOOGLE = '/auth/login/google';
  static const String AUTH_LOGOUT = '/auth/logout';
  static const String AUTH_ME = '/auth/me';

  // Endpoints - Device Management
  static const String DEVICE_CHANGE_REQUEST = '/auth/device/change-request';
  static const String DEVICE_VERIFY_CHANGE = '/auth/device/verify-change';
  static const String DEVICE_CANCEL_REQUEST = '/auth/device/cancel-request';

  // Endpoints - Businesses
  static const String GET_ALL_BUSINESSES = '/businesses';
  static const String GET_NEARBY_BUSINESSES = '/businesses/nearby';
  static const String SEARCH_BUSINESSES = '/businesses/search';
  static String GET_BUSINESS_DETAIL(int businessId) => '/businesses/$businessId';

  // Headers
  static const Map<String, String> HEADERS = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // Timeouts
  static const Duration CONNECTION_TIMEOUT = Duration(seconds: 30);
  static const Duration RECEIVE_TIMEOUT = Duration(seconds: 30);

  // Rate limiting
  static const int MAX_REQUESTS_PER_MINUTE = 60;
}
