import '../../../../repository/auth/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../helper/logger/app_logger.dart';
import '../../../../model/auth/signup_request.dart';
import '../../../s02_auth/providers/signup_provider.dart';
import '../../../s20_profile/providers/profile_provider.dart';
import '../../providers/workspace_settings_provider.dart';
import '../../../../core/theme/app_text.dart';

/// S03 — Workspace Personalization
///
/// Per brief:
///  • Select NSE/BSE, cash, futures and options; watchlists; chart defaults;
///    language and alerts.
///  • Set paper capital (example: ₹1,00,000) and beginner/intermediate/advanced
///    density.
///  • Explain that a risk questionnaire does not guarantee suitability.
class PersonalizationScreen extends ConsumerStatefulWidget {
  const PersonalizationScreen({super.key});

  @override
  ConsumerState<PersonalizationScreen> createState() =>
      _PersonalizationScreenState();
}

class _PersonalizationScreenState
    extends ConsumerState<PersonalizationScreen> {
  // Markets
  late Set<String> _exchanges;
  late Set<String> _segments;

  // Watchlists
  late Set<String> _watchlists;

  // Chart defaults
  late String _chartType;
  late String _timeframe;

  // Language
  late String _language;

  // Alerts
  late bool _priceAlerts;
  late bool _signalAlerts;
  late bool _orderAlerts;

  // Paper capital
  static const List<int> _capitalPresets = [100000, 500000, 1000000];
  late int _capital;
  late bool _customCapital;
  final TextEditingController _customController = TextEditingController();

  // Density
  late String _density;

  String? _error;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(workspaceSettingsProvider);
    _exchanges    = Set<String>.from(saved.exchanges);
    _segments     = Set<String>.from(saved.segments);
    _watchlists   = Set<String>.from(saved.watchlists);
    _chartType    = saved.chartType;
    _timeframe    = saved.timeframe;
    _language     = saved.language;
    _priceAlerts  = saved.priceAlerts;
    _signalAlerts = saved.signalAlerts;
    _orderAlerts  = saved.orderAlerts;
    _density      = saved.experienceLevel;

    // Restore capital — if not in presets, switch to Custom.
    if (_capitalPresets.contains(saved.paperCapital)) {
      _capital       = saved.paperCapital;
      _customCapital = false;
    } else {
      _capital       = saved.paperCapital;
      _customCapital = true;
      _customController.text = saved.paperCapital.toString();
    }
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  // UNUSED (paper-capital UI hidden) — restore together with _buildCapital:
  // /// Indian digit grouping: 1,00,000
  // String _formatInr(int value) {
  //   final s = value.toString();
  //   if (s.length <= 3) return '₹$s';
  //   final last3 = s.substring(s.length - 3);
  //   var rest = s.substring(0, s.length - 3);
  //   final parts = <String>[];
  //   while (rest.length > 2) {
  //     parts.insert(0, rest.substring(rest.length - 2));
  //     rest = rest.substring(0, rest.length - 2);
  //   }
  //   if (rest.isNotEmpty) parts.insert(0, rest);
  //   return '₹${parts.join(',')},$last3';
  // }

  void _toggle(Set<String> set, String value) {
    setState(() {
      if (set.contains(value)) {
        set.remove(value);
      } else {
        set.add(value);
      }
      _error = null;
    });
  }

  Future<void> _launch() async {
    if (_exchanges.isEmpty || _segments.isEmpty) {
      setState(() => _error = 'Select at least one exchange and one segment.');
      return;
    }
    if (_customCapital) {
      final v =
      int.tryParse(_customController.text.replaceAll(',', '').trim());
      if (v == null || v < 10000) {
        setState(
                () => _error = 'Enter a paper capital of ₹10,000 or more.');
        return;
      }
      _capital = v;
    }

    final settings = WorkspaceSettings(
      exchanges:       Set<String>.from(_exchanges),
      segments:        Set<String>.from(_segments),
      watchlists:      Set<String>.from(_watchlists),
      chartType:       _chartType,
      timeframe:       _timeframe,
      language:        _language,
      priceAlerts:     _priceAlerts,
      signalAlerts:    _signalAlerts,
      orderAlerts:     _orderAlerts,
      paperCapital:    _capital,
      experienceLevel: _density,
    );

    final signup = ref.read(signupProvider.notifier);
    final createdAccount = signup.hasPendingSignup;

    // A sign-up is pending → create the account with these choices.
    if (createdAccount) {
      final alerts = AlertPreferences(
        price:  _priceAlerts,
        signal: _signalAlerts,
        order:  _orderAlerts,
      );
      final ok = await signup.createAccount(
        SignupPreferences(
          exchanges:            _exchanges.toList(),
          segments:             _segments.toList(),
          watchlists:           _watchlists.toList(),
          defaultTimeframe:     _timeframe,
          notificationsEnabled: alerts.anyEnabled,
          alerts:               alerts,
        ),
      );
      if (!mounted) return;
      if (!ok) return; // error is shown on this screen
    }

    // Keep the choices on the device for the rest of the app.
    await ref.read(workspaceSettingsProvider.notifier).save(settings);
    AppLogger.i('Workspace settings saved');

    if (!mounted) return;
    if (createdAccount) {
      // Signup done → back to the login screen.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Account created. Please log in to continue.')),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } else {
      // Already logged in → also save the choices on the server profile.
      final auth = ref.read(authRepositoryProvider);
      final wasLoggedIn = auth.isLoggedIn;
      await _syncPreferencesToProfile();
      if (!mounted) return;
      // Session expired during the sync → stay on the login screen.
      if (wasLoggedIn && !auth.isLoggedIn) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/dashboard',
        (route) => false,
      );
    }
  }

  /// Sends the chosen preferences to /api/v1/users/me/profile. They are
  /// already stored on the device, so a failure only shows a message and the
  /// user continues to the dashboard.
  Future<void> _syncPreferencesToProfile() async {
    // profileProvider is autoDispose → keep it alive during the request.
    final keepAlive = ref.listenManual(profileProvider, (_, __) {});
    try {
      await ref.read(profileProvider.notifier).savePreferences(
        exchanges:        _exchanges.toList(),
        segments:         _segments.toList(),
        watchlists:       _watchlists.toList(),
        defaultTimeframe: _timeframe,
        alerts: {
          'price':  _priceAlerts,
          'signal': _signalAlerts,
          'order':  _orderAlerts,
        },
      );
    } on ApiException catch (e) {
      if (mounted && !e.isUnauthorized) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved on this device. ${e.message}')),
        );
      }
    } catch (e, st) {
      AppLogger.e('Preferences sync failed', error: e, stackTrace: st);
    } finally {
      keepAlive.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final signupState = ref.watch(signupProvider);
    final errorText = _error ?? signupState.error;
    final palette = context.palette;
    final currentThemeMode = ref.watch(themeModeProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          flexibleSpace: const GradientHeaderBackground(),
          backgroundColor: Colors.transparent,
          foregroundColor: palette.onGradient,
          iconTheme: IconThemeData(color: palette.onGradient),
          title: Text(
            'Workspace Setup',
            style: AppTypography.titleLarge.copyWith(color: palette.onGradient),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Configure Your Workspace',
                          style: AppTypography.titleLarge.copyWith(
                            color: palette.textPrimary,
                          )),
                      const SizedBox(height: 8),
                      Text(
                        'Choose your markets, defaults and paper capital. '
                            'You can change these later in Profile.',
                        style: AppTypography.bodySmall.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      _section('Theme'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final mode in ThemeMode.values)
                            _chip(
                              switch (mode) {
                                ThemeMode.light => 'Light',
                                ThemeMode.dark => 'Dark',
                                ThemeMode.system => 'System',
                              },
                              currentThemeMode == mode,
                              () => ref
                                  .read(themeModeProvider.notifier)
                                  .setThemeMode(mode),
                            ),
                        ],
                      ),
                      _section('Exchanges'),
                    _multiChips(['NSE', 'BSE'], _exchanges),
                    _section('Segments'),
                    _multiChips(['Cash', 'Futures', 'Options'], _segments),
                    _section('Watchlists'),
                    _multiChips(
                      ['Nifty 50', 'Bank Nifty', 'Sensex', 'My Watchlist'],
                      _watchlists,
                    ),
                    _section('Default Timeframe'),
                    _singleChips(['1m', '5m', '15m', '1h', '1D'], _timeframe,
                            (v) => _timeframe = v),
// NOT IN SIGNUP PAYLOAD (commented, UI hidden): Chart type + Language
                    // _section('Chart Type'),
                    // _singleChips(['Candles', 'Line', 'Bars'], _chartType,
                    // (v) => _chartType = v),
                    // _section('Language'),
                    // _singleChips(['English', 'हिन्दी'], _language,
                    // (v) => _language = v),
                    _section('Alerts'),
                    _alertSwitch('Price alerts', _priceAlerts,
                            (v) => _priceAlerts = v),
                    _alertSwitch('Strategy signals', _signalAlerts,
                            (v) => _signalAlerts = v),
                    _alertSwitch('Paper order updates', _orderAlerts,
                            (v) => _orderAlerts = v),
// NOT IN SIGNUP PAYLOAD (commented, UI hidden): Paper Capital + Experience Level
                    // _section('Virtual Paper Capital'),
                    // _buildCapital(),
                    // _section('Experience Level'),
                    // _singleChips(['Beginner', 'Intermediate', 'Advanced'],
                    // _density, (v) => _density = v),
                    // const SizedBox(height: 6),
                    // Text(
                    // 'Sets how much detail screens show.',
                    // style: AppTypography.bodySmall.copyWith(
                    // color: AppColors.lightTextSoft,
                    // ),
                    // ),
                    const SizedBox(height: 24),
                    _buildRiskNote(),
                    if (errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorText,
                        style: AppTypography.bodySmall
                            .copyWith(color: palette.bearishText),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Container(
                height: 48,
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.subscribeRing,
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                ),
                child: Material(
                  color: AppColors.cardDark,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: signupState.isLoading ? null : _launch,
                    child: Center(
                      child: signupState.isLoading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.onGradient,
                              ),
                            )
                          : context.reusableText(
                              text: 'Launch Workspace',
                              role: AppTextRole.heading,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.onGradient,
                              letterSpacing: 0.3,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Text(title, style: AppTypography.titleMedium.copyWith(
      color: context.palette.textPrimary,
    )),
  );

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    final palette = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.cardDark : palette.elevatedSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.subscribeRing : palette.border,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: context.reusableText(
            text: label,
            role: AppTextRole.heading,
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? palette.onGradient : palette.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _multiChips(List<String> options, Set<String> selected) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          _chip(o, selected.contains(o), () => _toggle(selected, o)),
      ],
    );
  }

  Widget _singleChips(
      List<String> options, String current, void Function(String) onPick) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          _chip(o, current == o, () => setState(() => onPick(o))),
      ],
    );
  }

  Widget _alertSwitch(String label, bool value, void Function(bool) onSet) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label, style: AppTypography.bodyMedium.copyWith(
        color: context.palette.textPrimary,
      )),
      value: value,
      activeThumbColor: AppColors.subscribeRing,
      onChanged: (v) => setState(() => onSet(v)),
    );
  }

  // UNUSED (paper-capital UI hidden) — restore with the 'Virtual Paper Capital' section:
  // Widget _buildCapital() {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.stretch,
  //     children: [
  //       Wrap(
  //         spacing: 8,
  //         runSpacing: 8,
  //         children: [
  //           for (final p in _capitalPresets)
  //             _chip(_formatInr(p), !_customCapital && _capital == p, () {
  //               setState(() {
  //                 _customCapital = false;
  //                 _capital = p;
  //                 _error = null;
  //               });
  //             }),
  //           _chip('Custom', _customCapital, () {
  //             setState(() {
  //               _customCapital = true;
  //               _error = null;
  //             });
  //           }),
  //         ],
  //       ),
  //       if (_customCapital) ...[
  //         const SizedBox(height: 12),
  //         TextField(
  //           controller: _customController,
  //           keyboardType: TextInputType.number,
  //           style: AppTypography.tabularFigures.copyWith(
  //             color: AppColors.lightText,
  //           ),
  //           decoration: InputDecoration(
  //             labelText: 'Paper capital',
  //             prefixText: '₹ ',
  //             prefixStyle: AppTypography.bodyMedium.copyWith(
  //               color: AppColors.lightText,
  //             ),
  //             labelStyle: AppTypography.bodySmall.copyWith(
  //               color: AppColors.lightTextSoft,
  //             ),
  //             filled: true,
  //             fillColor: AppColors.lightFieldFill,
  //             border: OutlineInputBorder(
  //               borderRadius: BorderRadius.circular(10),
  //               borderSide: const BorderSide(color: AppColors.lightFieldBorder),
  //             ),
  //             enabledBorder: OutlineInputBorder(
  //               borderRadius: BorderRadius.circular(10),
  //               borderSide: const BorderSide(color: AppColors.lightFieldBorder),
  //             ),
  //             focusedBorder: OutlineInputBorder(
  //               borderRadius: BorderRadius.circular(10),
  //               borderSide:
  //                   const BorderSide(color: AppColors.primaryBullish),
  //             ),
  //           ),
  //         ),
  //       ],
  //     ],
  //   );
  // }

  /// Risk questionnaire disclaimer
  Widget _buildRiskNote() {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, size: 20, color: palette.warningText),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'A risk questionnaire is indicative only and does not '
                  'guarantee suitability. Paper trading carries no real money; '
                  'live markets involve risk.',
              style: AppTypography.bodySmall.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}