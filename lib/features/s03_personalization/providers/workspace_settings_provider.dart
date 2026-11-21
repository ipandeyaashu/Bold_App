import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/shared_prefs_provider.dart';

// ---------------------------------------------------------------------------
// Keys
// ---------------------------------------------------------------------------
const _kOnboardingDone  = 'ws_onboardingDone';
const _kExchanges       = 'ws_exchanges';
const _kSegments        = 'ws_segments';
const _kWatchlists      = 'ws_watchlists';
const _kChartType       = 'ws_chartType';
const _kTimeframe       = 'ws_timeframe';
const _kLanguage        = 'ws_language';
const _kPriceAlerts     = 'ws_priceAlerts';
const _kSignalAlerts    = 'ws_signalAlerts';
const _kOrderAlerts     = 'ws_orderAlerts';
const _kPaperCapital    = 'ws_paperCapital';
const _kExperienceLevel = 'ws_experienceLevel';

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------
class WorkspaceSettings {
  const WorkspaceSettings({
    this.onboardingDone  = false,
    this.exchanges       = const {'NSE'},
    this.segments        = const {'Cash'},
    this.watchlists      = const {'Nifty 50'},
    this.chartType       = 'Candles',
    this.timeframe       = '15m',
    this.language        = 'English',
    this.priceAlerts     = true,
    this.signalAlerts    = true,
    this.orderAlerts     = true,
    this.paperCapital    = 100000,
    this.experienceLevel = 'Beginner',
  });

  final bool        onboardingDone;
  final Set<String> exchanges;
  final Set<String> segments;
  final Set<String> watchlists;
  final String      chartType;
  final String      timeframe;
  final String      language;
  final bool        priceAlerts;
  final bool        signalAlerts;
  final bool        orderAlerts;
  final int         paperCapital;
  final String      experienceLevel;

  WorkspaceSettings copyWith({
    bool?        onboardingDone,
    Set<String>? exchanges,
    Set<String>? segments,
    Set<String>? watchlists,
    String?      chartType,
    String?      timeframe,
    String?      language,
    bool?        priceAlerts,
    bool?        signalAlerts,
    bool?        orderAlerts,
    int?         paperCapital,
    String?      experienceLevel,
  }) {
    return WorkspaceSettings(
      onboardingDone:  onboardingDone  ?? this.onboardingDone,
      exchanges:       exchanges       ?? this.exchanges,
      segments:        segments        ?? this.segments,
      watchlists:      watchlists      ?? this.watchlists,
      chartType:       chartType       ?? this.chartType,
      timeframe:       timeframe       ?? this.timeframe,
      language:        language        ?? this.language,
      priceAlerts:     priceAlerts     ?? this.priceAlerts,
      signalAlerts:    signalAlerts    ?? this.signalAlerts,
      orderAlerts:     orderAlerts     ?? this.orderAlerts,
      paperCapital:    paperCapital    ?? this.paperCapital,
      experienceLevel: experienceLevel ?? this.experienceLevel,
    );
  }
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------
class WorkspaceSettingsNotifier extends Notifier<WorkspaceSettings> {
  @override
  WorkspaceSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return _fromPrefs(prefs);
  }

  static WorkspaceSettings _fromPrefs(SharedPreferences prefs) {
    return WorkspaceSettings(
      onboardingDone:  prefs.getBool(_kOnboardingDone)   ?? false,
      exchanges:       Set<String>.from(
                         prefs.getStringList(_kExchanges)  ?? ['NSE']),
      segments:        Set<String>.from(
                         prefs.getStringList(_kSegments)   ?? ['Cash']),
      watchlists:      Set<String>.from(
                         prefs.getStringList(_kWatchlists) ?? ['Nifty 50']),
      chartType:       prefs.getString(_kChartType)        ?? 'Candles',
      timeframe:       prefs.getString(_kTimeframe)        ?? '15m',
      language:        prefs.getString(_kLanguage)         ?? 'English',
      priceAlerts:     prefs.getBool(_kPriceAlerts)        ?? true,
      signalAlerts:    prefs.getBool(_kSignalAlerts)       ?? true,
      orderAlerts:     prefs.getBool(_kOrderAlerts)        ?? true,
      paperCapital:    prefs.getInt(_kPaperCapital)        ?? 100000,
      experienceLevel: prefs.getString(_kExperienceLevel)  ?? 'Beginner',
    );
  }

  Future<void> save(WorkspaceSettings s) async {
    // Mark onboarding complete, then update state.
    final saved = s.copyWith(onboardingDone: true);
    state = saved;

    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(  _kOnboardingDone,  saved.onboardingDone);
    await prefs.setStringList(_kExchanges,   saved.exchanges.toList());
    await prefs.setStringList(_kSegments,    saved.segments.toList());
    await prefs.setStringList(_kWatchlists,  saved.watchlists.toList());
    await prefs.setString(_kChartType,       saved.chartType);
    await prefs.setString(_kTimeframe,       saved.timeframe);
    await prefs.setString(_kLanguage,        saved.language);
    await prefs.setBool(  _kPriceAlerts,     saved.priceAlerts);
    await prefs.setBool(  _kSignalAlerts,    saved.signalAlerts);
    await prefs.setBool(  _kOrderAlerts,     saved.orderAlerts);
    await prefs.setInt(   _kPaperCapital,    saved.paperCapital);
    await prefs.setString(_kExperienceLevel, saved.experienceLevel);
  }
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------
final workspaceSettingsProvider =
    NotifierProvider<WorkspaceSettingsNotifier, WorkspaceSettings>(
  WorkspaceSettingsNotifier.new,
);
