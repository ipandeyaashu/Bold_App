import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bold_button.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../providers/workspace_settings_provider.dart';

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

  /// Indian digit grouping: 1,00,000
  String _formatInr(int value) {
    final s = value.toString();
    if (s.length <= 3) return '₹$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹${parts.join(',')},$last3';
  }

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

    await ref.read(workspaceSettingsProvider.notifier).save(
          WorkspaceSettings(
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
          ),
        );

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: Colors.transparent,
        title: const Text('Workspace Setup'),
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
                          color: AppColors.lightText,
                        )),
                    const SizedBox(height: 8),
                    Text(
                      'Choose your markets, defaults and paper capital. '
                          'You can change these later in Profile.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.lightTextSoft,
                      ),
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
                    _section('Chart Defaults'),
                    _singleChips(['Candles', 'Line', 'Bars'], _chartType,
                            (v) => _chartType = v),
                    const SizedBox(height: 8),
                    _singleChips(['1m', '5m', '15m', '1h', '1D'], _timeframe,
                            (v) => _timeframe = v),
                    _section('Language'),
                    _singleChips(['English', 'हिन्दी'], _language,
                            (v) => _language = v),
                    _section('Alerts'),
                    _alertSwitch('Price alerts', _priceAlerts,
                            (v) => _priceAlerts = v),
                    _alertSwitch('Strategy signals', _signalAlerts,
                            (v) => _signalAlerts = v),
                    _alertSwitch('Paper order updates', _orderAlerts,
                            (v) => _orderAlerts = v),
                    _section('Virtual Paper Capital'),
                    _buildCapital(),
                    _section('Experience Level'),
                    _singleChips(['Beginner', 'Intermediate', 'Advanced'],
                        _density, (v) => _density = v),
                    const SizedBox(height: 6),
                    Text(
                      'Sets how much detail screens show.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.lightTextSoft,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildRiskNote(),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: AppTypography.bodySmall
                            .copyWith(color: AppColors.bearishLoss),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: BoldButton(text: 'Launch Workspace', onPressed: _launch),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Text(title, style: AppTypography.titleMedium.copyWith(
      color: AppColors.lightText,
    )),
  );

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      // On white bg: selected = tinted green fill, unselected = light grey
      selectedColor: AppColors.primaryBullish.withValues(alpha: 0.12),
      backgroundColor: const Color(0xFFF2F4F7),
      side: BorderSide(
        color: selected ? AppColors.primaryBullish : const Color(0xFFD0D7E2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      labelStyle: AppTypography.bodyMedium.copyWith(
        color: selected ? AppColors.primaryBullish : AppColors.lightTextSoft,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onTap(),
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
        color: AppColors.lightText,
      )),
      value: value,
      activeThumbColor: AppColors.primaryBullish,
      onChanged: (v) => setState(() => onSet(v)),
    );
  }

  Widget _buildCapital() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in _capitalPresets)
              _chip(_formatInr(p), !_customCapital && _capital == p, () {
                setState(() {
                  _customCapital = false;
                  _capital = p;
                  _error = null;
                });
              }),
            _chip('Custom', _customCapital, () {
              setState(() {
                _customCapital = true;
                _error = null;
              });
            }),
          ],
        ),
        if (_customCapital) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _customController,
            keyboardType: TextInputType.number,
            style: AppTypography.tabularFigures.copyWith(
              color: AppColors.lightText,
            ),
            decoration: InputDecoration(
              labelText: 'Paper capital',
              prefixText: '₹ ',
              prefixStyle: AppTypography.bodyMedium.copyWith(
                color: AppColors.lightText,
              ),
              labelStyle: AppTypography.bodySmall.copyWith(
                color: AppColors.lightTextSoft,
              ),
              filled: true,
              fillColor: const Color(0xFFF2F4F7),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFD0D7E2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFD0D7E2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:
                    const BorderSide(color: AppColors.primaryBullish),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Risk questionnaire disclaimer
  Widget _buildRiskNote() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD0D7E2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, size: 20, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'A risk questionnaire is indicative only and does not '
                  'guarantee suitability. Paper trading carries no real money; '
                  'live markets involve risk.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.lightTextSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
