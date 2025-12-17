class AppConstants {
  // App
  static const String APP_NAME = 'Order QR System';
  static const String APP_VERSION = '1.0.0';

  // API
  static const int API_TIMEOUT = 30;
  static const int MAX_RETRIES = 3;

  // Local Storage Keys
  static const String DEVICE_ID_KEY = 'device_id';
  static const String FCM_TOKEN_KEY = 'fcm_token';
  static const String LAST_SYNC_KEY = 'last_sync';

  // QR
  static const int QR_TOKEN_LENGTH = 32;
  static const int PICKUP_TOKEN_LENGTH = 16;

  // Order Status
  static const String STATUS_PENDING = 'pending';
  static const String STATUS_READY = 'ready';
  static const String STATUS_DELIVERED = 'delivered';
  static const String STATUS_CANCELLED = 'cancelled';

  // Pagination
  static const int DEFAULT_PAGE_SIZE = 20;
  static const int MAX_PAGE_SIZE = 100;

  // Timeouts
  static const int SPLASH_DURATION = 2; // seconds
  static const int SNACKBAR_DURATION = 3; // seconds
}
