class AppConstants {
  // ====== ENVIRONMENT CONFIGURATION ======
  // Set to TRUE for production (remote server)
  // Automatically set to TRUE for production (release mode) and FALSE for development (debug mode)

  // Base URLs
  // Use localhost for Web, otherwise use the specific IP (for Android Emulator/Device)

  static const String _productionBaseUrl =
      'https://ls-shaho.com/demo/api/customer_app_api.php';

  static bool get isProduction => true;
  static String get baseUrl => _productionBaseUrl;

  static String get stickerBaseUrl =>
      'https://ls-shaho.com/demo/admin_panel/api/sticker_api.php';

  static String get waybillBaseUrl =>
      'https://ls-shaho.com/demo/admin_panel/pages/';

  static String get addressApiUrl =>
      'https://ls-shaho.com/demo/admin_panel/file_addresses/address_api.php';

  // API Actions
  static const String loginAction = 'login';
  static const String getShipmentsAction = 'getShipments';
  static const String getUserShipmentsAction = 'getUserShipments';
  static const String getHomeDataAction = 'getHomeData';
  static const String getShipmentDetailsAction = 'getShipmentDetails';
  static const String getBranchesAction = 'getBranches';
  static const String getAllStatusesAction = 'getAllStatuses';
  static const String updateShipmentStatusAction = 'updateShipmentStatus';
  static const String registerAction = 'register';

  // ====== BRAND COLORS ======
  // Primary brand color from company logo
  static const int primaryColorValue = 0xFF455A64; // Steel/Silver
  static const int accentColorValue = 0xFF78909C; // Silver Gray
}
