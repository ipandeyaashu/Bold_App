import 'dart:typed_data';
import '../../core/utils/profile_image.dart';
import '../research/research_call.dart';

/// Response of GET /api/v1/home
/// { user, preferences, subscriptions, calls: { equity, fo, commodity } }
class HomeData {
  final HomeUser user;
  final String market;
  final List<String> watchlists;
  final Map<HomeSegment, HomeSegmentData> segments;

  const HomeData({
    required this.user,
    required this.market,
    required this.watchlists,
    required this.segments,
  });

  HomeSegmentData segment(HomeSegment s) => segments[s]!;

  factory HomeData.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final calls = json['calls'];
    if (user is! Map || calls is! Map) {
      throw const FormatException('user / calls missing');
    }
    final prefs = _map(json['preferences']);
    final subscriptions = _map(json['subscriptions']);

    return HomeData(
      user: HomeUser.fromJson(_map(user)),
      market: prefs['market']?.toString() ?? 'NSE',
      watchlists: [
        if (prefs['watchlists'] is List)
          for (final w in prefs['watchlists'] as List) w.toString(),
      ],
      segments: {
        for (final s in HomeSegment.values)
          s: HomeSegmentData.fromJson(
            _map(calls[s.key]),
            subscribed: _map(subscriptions[s.key])['active'] == true,
          ),
      },
    );
  }

  static Map<String, dynamic> _map(dynamic v) =>
      v is Map ? v.map((k, v) => MapEntry(k.toString(), v)) : {};
}

class HomeUser {
  final String id;
  final String fullName;
  final String? profileImage;

  /// Decoded once here, not on every rebuild. null when the image is a URL.
  final Uint8List? imageBytes;

  const HomeUser({
    required this.id,
    required this.fullName,
    this.profileImage,
    this.imageBytes,
  });

  factory HomeUser.fromJson(Map<String, dynamic> json) {
    final image = json['profile_image']?.toString();
    return HomeUser(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString().trim() ?? '',
      profileImage: image,
      imageBytes: ProfileImage.decode(image),
    );
  }
}

/// The three blocks of `subscriptions` and `calls`.
enum HomeSegment {
  equity('equity', 'Equity', 'EQUITY'),
  fo('fo', 'F&O', 'FO'),
  commodity('commodity', 'Commodity', 'COMMODITY');

  /// Key in the home response.
  final String key;
  final String label;

  /// Argument of the /subscription route.
  final String planCode;

  const HomeSegment(this.key, this.label, this.planCode);
}

class HomeSegmentData {
  final bool subscribed;

  /// All calls of the segment; [calls] may hold only the latest few.
  final int total;
  final List<ResearchCall> calls;

  const HomeSegmentData({
    required this.subscribed,
    required this.total,
    required this.calls,
  });

  /// Empty when not subscribed, so live prices are never shown locked users.
  List<ResearchCall> get liveCalls =>
      subscribed ? [for (final c in calls) if (c.isLive) c] : const [];

  List<ResearchCall> get exitedCalls =>
      [for (final c in calls) if (!c.isLive) c];

  factory HomeSegmentData.fromJson(
      Map<String, dynamic> json, {
        required bool subscribed,
      }) {
    final calls = <ResearchCall>[];
    final items = json['items'];
    if (items is List) {
      for (final item in items) {
        if (item is! Map<String, dynamic>) continue;
        try {
          calls.add(ResearchCall.fromJson(item));
        } on FormatException {
          // One bad call must not break the whole Home screen.
        }
      }
    }
    final total = json['total'];
    return HomeSegmentData(
      subscribed: subscribed,
      total: total is num ? total.toInt() : calls.length,
      calls: calls,
    );
  }
}