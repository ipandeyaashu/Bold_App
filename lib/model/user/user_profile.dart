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
  });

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