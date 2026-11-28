/// Alert toggles. Sent as a flat map: { "price": true, "signal": true, "order": true }.
class AlertPreferences {
  final bool price;
  final bool signal;
  final bool order;

  const AlertPreferences({
    this.price = true,
    this.signal = true,
    this.order = true,
  });

  bool get anyEnabled => price || signal || order;

  Map<String, dynamic> toJson() => {
    'price': price,
    'signal': signal,
    'order': order,
  };

  factory AlertPreferences.fromJson(Map<String, dynamic> json) =>
      AlertPreferences(
        price: json['price'] as bool? ?? true,
        signal: json['signal'] as bool? ?? true,
        order: json['order'] as bool? ?? true,
      );
}

/// `preferences` object of the signup body.
///
/// Chosen by the user on the personalization screen:
///   exchanges, segments, watchlists, defaultTimeframe, alerts
/// Fixed values (not shown in the UI):
///   market, timezone, currency, theme
/// Derived: notificationsEnabled (true when any alert is on).
class SignupPreferences {
  final String market;
  final String timezone;
  final String currency;
  final String defaultTimeframe;
  final String theme;
  final bool notificationsEnabled;
  final List<String> exchanges;
  final List<String> segments;
  final List<String> watchlists;
  final AlertPreferences alerts;

  const SignupPreferences({
    this.market = 'NSE',
    this.timezone = 'Asia/Kolkata',
    this.currency = 'INR',
    this.defaultTimeframe = '1D',
    this.theme = 'system',
    this.notificationsEnabled = true,
    this.exchanges = const ['NSE', 'BSE'],
    this.segments = const ['Cash', 'Futures', 'Options'],
    this.watchlists = const ['Nifty 50', 'Bank Nifty'],
    this.alerts = const AlertPreferences(),
  });

  Map<String, dynamic> toJson() => {
    'market': market,
    'timezone': timezone,
    'currency': currency,
    'default_timeframe': defaultTimeframe,
    'theme': theme,
    'notifications_enabled': notificationsEnabled,
    'exchanges': exchanges,
    'segments': segments,
    'watchlists': watchlists,
    'alerts': alerts.toJson(),
  };

  factory SignupPreferences.fromJson(Map<String, dynamic> json) =>
      SignupPreferences(
        market: json['market'] as String? ?? 'NSE',
        timezone: json['timezone'] as String? ?? 'Asia/Kolkata',
        currency: json['currency'] as String? ?? 'INR',
        defaultTimeframe: json['default_timeframe'] as String? ?? '1D',
        theme: json['theme'] as String? ?? 'system',
        notificationsEnabled: json['notifications_enabled'] as bool? ?? true,
        exchanges: _strings(json['exchanges']),
        segments: _strings(json['segments']),
        watchlists: _strings(json['watchlists']),
        alerts: json['alerts'] is Map<String, dynamic>
            ? AlertPreferences.fromJson(json['alerts'] as Map<String, dynamic>)
            : const AlertPreferences(),
      );

  static List<String> _strings(dynamic v) =>
      v is List ? v.map((e) => e.toString()).toList() : <String>[];
}

/// Body of POST /api/v1/auth/signup.
///
/// NOTE: JSON keys are defined ONLY in [toJson].
class SignupRequest {
  final String fullName;
  final String email;
  final String mobile;
  final int age;
  final String password;
  final SignupPreferences preferences;

  const SignupRequest({
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.age,
    required this.password,
    this.preferences = const SignupPreferences(),
  });

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'email': email,
    'mobile': mobile,
    'age': age,
    'password': password,
    'preferences': preferences.toJson(),
  };
}