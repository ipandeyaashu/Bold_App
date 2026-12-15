class ApiEndpoints {
  ApiEndpoints._();

  // Production Render Backend URL
  static const String baseUrl = 'https://bold-trading-platform.onrender.com/v1';
  static const String wsStreamUrl = 'wss://bold-trading-platform.onrender.com/v1/stream/market';

  // Auth API (separate host from the rest of the app)
  static const String authBaseUrl = 'http://189.72.179.174';
  static const String signup = '$authBaseUrl/api/v1/auth/signup';
  static const String login = '$authBaseUrl/api/v1/auth/login';
  static const String logout = '$authBaseUrl/api/v1/auth/logout';
  static const String refresh = '$authBaseUrl/api/v1/auth/refresh';

  // Forgot password flow: forgot-password → verify-otp → reset-password
  static const String forgotPassword = '$authBaseUrl/api/v1/auth/forgot-password';
  static const String forgotPasswordVerifyOtp = '$authBaseUrl/api/v1/auth/verify-otp';
  static const String resetPassword = '$authBaseUrl/api/v1/auth/reset-password';

  // Research calls (live / exited) – same host as auth
  static const String instrumentsEquity = '$authBaseUrl/api/v1/instruments/equity';
  static const String instrumentsFo = '$authBaseUrl/api/v1/instruments/fo';
  static const String instrumentsCommodities = '$authBaseUrl/api/v1/instruments/commodities';

  // Subscriptions – same host as auth
  static const String subscriptionPlans = '$authBaseUrl/api/v1/subscriptions/plans';
  static const String subscriptionCheckout = '$authBaseUrl/api/v1/subscriptions/checkout';
  static const String subscriptionMe = '$authBaseUrl/api/v1/subscriptions/me';

  // Current user (profile) – same host as auth
  static const String userMe = '$authBaseUrl/api/v1/users/me';
  static const String userProfile = '$authBaseUrl/api/v1/users/me/profile';

  // Scanners (S08) – Trading App API v1.0.0
  static const String liveScanners = '$authBaseUrl/api/v1/scanners';
  static String scannerById(String id) => '$liveScanners/$id';
  static String scannerRun(String id) => '$liveScanners/$id/run';
  static String scannerRuns(String id) => '$liveScanners/$id/runs';
  static String scannerCalls(String id) => '$liveScanners/$id/calls';

  // Algos (S12) – Trading App API v1.0.0
  static const String liveAlgos = '$authBaseUrl/api/v1/algos';
  static String algoById(String id) => '$liveAlgos/$id';
  static String algoActivate(String id) => '$liveAlgos/$id/activate';
  static String algoPause(String id) => '$liveAlgos/$id/pause';
  static String algoRun(String id) => '$liveAlgos/$id/run';
  static String algoRuns(String id) => '$liveAlgos/$id/runs';
  static String algoCalls(String id) => '$liveAlgos/$id/calls';

  // Instrument detail (S15 leg lookup) – Trading App API v1.0.0
  static String instrumentById(String id) =>
      '$authBaseUrl/api/v1/instruments/$id';

  // Auth & Workspace
  static const String otpRequest = '$baseUrl/auth/otp/request';
  static const String otpVerify = '$baseUrl/auth/otp/verify';
  static const String me = '$baseUrl/me';
  static const String entitlements = '$baseUrl/entitlements';

  // Market Data
  static const String marketStatus = '$baseUrl/market/status';
  static const String searchInstruments = '$baseUrl/instruments/search';
  static const String quotes = '$baseUrl/market/quotes';
  static const String candles = '$baseUrl/market/candles';
  static const String indices = '$baseUrl/market/indices';
  static const String optionChain = '$baseUrl/market/option-chain';

  // Scanner & Research
  static const String scanners = '$baseUrl/scanners';
  static const String alerts = '$baseUrl/alerts';
  static const String researchInstrument = '$baseUrl/research/instruments';
  static const String aiResearchAsk = '$baseUrl/research/ask';

  // Algo & Paper Trading
  static const String strategies = '$baseUrl/strategies';
  static const String backtests = '$baseUrl/backtests';
  static const String paperAccounts = '$baseUrl/paper/accounts';
  static const String paperOrders = '$baseUrl/paper/orders';
  static const String paperPositions = '$baseUrl/paper/positions';
  static const String paperLedger = '$baseUrl/paper/ledger';
  static const String signals = '$baseUrl/signals';

  // Brokers & Admin
  static const String brokers = '$baseUrl/brokers';
  static const String adminFeedHealth = '$baseUrl/admin/feed-health';
  static const String adminAudit = '$baseUrl/admin/audit';
}