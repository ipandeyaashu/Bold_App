/// Response of GET /api/v1/users/me
class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String? mobile;
  final int? age;
  final String? profileImage;
  final String role;
  final bool isActive;
  final bool isVerified;
  final UserPreferences preferences;

  /// Whether the user has an active subscription, as reported by the server.
  /// null → the API does not say (the app then uses its own record).
  final bool? isSubscribed;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.mobile,
    this.age,
    this.profileImage,
    this.role = 'user',
    this.isActive = true,
    this.isVerified = false,
    this.preferences = const UserPreferences(),
    this.isSubscribed,
  });

  /// Reads the subscription state from whichever shape the API uses.
  /// TODO: keep only the shape the backend really sends.
  ///   • `is_subscribed: true`
  ///   • `subscription: { is_active: true }` / `{ status: "active" }`
  static bool? _subscribed(Map<String, dynamic> json) {
    final flag = json['is_subscribed'] ??
        json['subscribed'] ??
        json['has_active_subscription'];
    if (flag is bool) return flag;
    final sub = json['subscription'];
    if (sub is Map) {
      final active = sub['is_active'] ?? sub['active'];
      if (active is bool) return active;
      final status = sub['status'];
      if (status is String) return status.toLowerCase() == 'active';
    }
    return null;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final email = json['email'] as String?;
    if (email == null || email.isEmpty) {
      throw const FormatException('email missing');
    }
    final prefs = json['preferences'];
    return UserProfile(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] as String? ?? '').trim(),
      email: email,
      mobile: json['mobile']?.toString(),
      age: (json['age'] as num?)?.toInt(),
      profileImage: json['profile_image'] as String?,
      role: json['role'] as String? ?? 'user',
      isActive: json['is_active'] as bool? ?? true,
      isVerified: json['is_verified'] as bool? ?? false,
      preferences: prefs is Map<String, dynamic>
          ? UserPreferences.fromJson(prefs)
          : const UserPreferences(),
      isSubscribed: _subscribed(json),
    );
  }

  /// Letter shown in the avatar when there is no profile picture.
  String get initial {
    final name = fullName.trim();
    if (name.isNotEmpty) return _first(name);
    if (email.isNotEmpty) return _first(email);
    return '?';
  }

  static String _first(String s) =>
      String.fromCharCode(s.runes.first).toUpperCase();

  bool get hasProfileImage => (profileImage ?? '').trim().isNotEmpty;
}

class UserPreferences {
  final String market;
  final String timezone;
  final String currency;
  final String defaultTimeframe;
  final String theme;
  final bool notificationsEnabled;
  final List<String> exchanges;
  final List<String> segments;
  final List<String> watchlists;
  final Map<String, bool> alerts;

  const UserPreferences({
    this.market = 'NSE',
    this.timezone = 'Asia/Kolkata',
    this.currency = 'INR',
    this.defaultTimeframe = '15m',
    this.theme = 'system',
    this.notificationsEnabled = true,
    this.exchanges = const [],
    this.segments = const [],
    this.watchlists = const [],
    this.alerts = const {},
  });

  /// JSON for the `preferences` object of PUT/PATCH /users/me/profile.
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
    'alerts': alerts,
  };

  UserPreferences copyWith({
    String? market,
    String? timezone,
    String? currency,
    String? defaultTimeframe,
    String? theme,
    bool? notificationsEnabled,
    List<String>? exchanges,
    List<String>? segments,
    List<String>? watchlists,
    Map<String, bool>? alerts,
  }) =>
      UserPreferences(
        market: market ?? this.market,
        timezone: timezone ?? this.timezone,
        currency: currency ?? this.currency,
        defaultTimeframe: defaultTimeframe ?? this.defaultTimeframe,
        theme: theme ?? this.theme,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        exchanges: exchanges ?? this.exchanges,
        segments: segments ?? this.segments,
        watchlists: watchlists ?? this.watchlists,
        alerts: alerts ?? this.alerts,
      );

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List?)?.map((e) => e.toString()).toList() ?? const [];

    final rawAlerts = json['alerts'];
    return UserPreferences(
      market: json['market'] as String? ?? 'NSE',
      timezone: json['timezone'] as String? ?? 'Asia/Kolkata',
      currency: json['currency'] as String? ?? 'INR',
      defaultTimeframe: json['default_timeframe'] as String? ?? '15m',
      theme: json['theme'] as String? ?? 'system',
      notificationsEnabled: json['notifications_enabled'] as bool? ?? true,
      exchanges: list('exchanges'),
      segments: list('segments'),
      watchlists: list('watchlists'),
      alerts: rawAlerts is Map
          ? rawAlerts.map((k, v) => MapEntry(k.toString(), v == true))
          : const {},
    );
  }
}