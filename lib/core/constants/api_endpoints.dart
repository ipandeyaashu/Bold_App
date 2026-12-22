class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://189.72.179.174',
  );

  static const String _api = '$baseUrl/api/v1';

  // Auth
  static const String signup = '$_api/auth/signup';
  static const String login = '$_api/auth/login';
  static const String logout = '$_api/auth/logout';
  static const String refresh = '$_api/auth/refresh';

  // Forgot password flow: forgot-password → verify-otp → reset-password
  static const String forgotPassword = '$_api/auth/forgot-password';
  static const String forgotPasswordVerifyOtp = '$_api/auth/verify-otp';
  static const String resetPassword = '$_api/auth/reset-password';

  static const String home = '$_api/home';

  // Research calls (live / exited)
  static const String instrumentsEquity = '$_api/instruments/equity';
  static const String instrumentsFo = '$_api/instruments/fo';
  static const String instrumentsCommodities = '$_api/instruments/commodities';

  // Instrument detail
  static String instrumentById(String id) => '$_api/instruments/$id';

  // Subscriptions
  static const String subscriptionPlans = '$_api/subscriptions/plans';
  static const String subscriptionCheckout = '$_api/subscriptions/checkout';
  static const String subscriptionMe = '$_api/subscriptions/me';

  // Current user (profile)
  static const String userMe = '$_api/users/me';
  static const String userProfile = '$_api/users/me/profile';

  // Scanners
  static const String liveScanners = '$_api/scanners';
  static String scannerById(String id) => '$liveScanners/$id';
  static String scannerRun(String id) => '$liveScanners/$id/run';
  static String scannerRuns(String id) => '$liveScanners/$id/runs';
  static String scannerCalls(String id) => '$liveScanners/$id/calls';

  // Algos
  static const String liveAlgos = '$_api/algos';
  static String algoById(String id) => '$liveAlgos/$id';
  static String algoActivate(String id) => '$liveAlgos/$id/activate';
  static String algoPause(String id) => '$liveAlgos/$id/pause';
  static String algoRun(String id) => '$liveAlgos/$id/run';
  static String algoRuns(String id) => '$liveAlgos/$id/runs';
  static String algoCalls(String id) => '$liveAlgos/$id/calls';
}