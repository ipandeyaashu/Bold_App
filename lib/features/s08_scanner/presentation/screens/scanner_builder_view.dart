import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/insight_widgets.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../../../repository/scanner/scanner_builder_api.dart';
import '../../providers/scanner_provider.dart';

const _fieldLabels = {
  'price': 'Price',
  'change_percent': 'Change %',
  'gap_percent': 'Gap %',
  'volatility_percent': 'Volatility %',
  'volume': 'Volume',
  'vwap': 'VWAP',
  'oi': 'Open interest',
  'symbol': 'Symbol',
};

const _operatorLabels = {
  'gt': 'above',
  'gte': 'at least',
  'lt': 'below',
  'lte': 'at most',
  'eq': 'equal to',
  'neq': 'not equal to',
  'contains': 'contains',
};

const _operatorSigns = {
  'gt': '>',
  'gte': '≥',
  'lt': '<',
  'lte': '≤',
  'eq': '=',
  'neq': '≠',
  'contains': 'contains',
};

const _vwap = r'$vwap';

/// Keys the server stores in `criteria` that the builder sends separately.
const _ruleKeys = [
  'rules',
  'preset',
  'rule_logic',
  'schedule',
  'alerts_enabled',
];

String _message(Object e) =>
    e is ApiException ? e.message : 'Something went wrong. Try again.';

class _Rule {
  static int _next = 0;
  final int key = _next++;
  String field;
  String operator;
  String value;
  _Rule(this.field, this.operator, this.value);

  factory _Rule.from(Map m) => _Rule(
      '${m['field']}', '${m['operator']}', '${m['value']}');

  bool get isComplete => field == 'symbol'
      ? value.trim().isNotEmpty
      : value == _vwap || double.tryParse(value.trim()) != null;

  Map<String, dynamic> toJson() => {
    'field': field,
    'operator': operator,
    'value': field == 'symbol' || value == _vwap
        ? value.trim()
        : double.parse(value.trim()),
  };

  String get summary => '${_fieldLabels[field] ?? field} '
      '${_operatorSigns[operator] ?? operator} '
      '${value == _vwap ? 'VWAP' : value}';
}

/// Build conditions, run them, then save.
class ScannerBuilderView extends ConsumerStatefulWidget {
  const ScannerBuilderView({super.key});

  @override
  ConsumerState<ScannerBuilderView> createState() => ScannerBuilderViewState();
}

class ScannerBuilderViewState extends ConsumerState<ScannerBuilderView> {
  ScannerSegment _segment = ScannerSegment.equity;
  List<_Rule> _rules = [_Rule('change_percent', 'gte', '1')];
  String _preset = 'custom';
  String? _presetNote;
  String _logic = 'AND';

  // Set while a saved scan is being edited.
  String? _editingId;
  String _name = '';
  bool _alerts = false;
  Map<String, dynamic> _baseCriteria = {};

  Map<String, dynamic>? _result;
  List<_Rule> _resultRules = const [];
  String _resultSignature = '';
  bool _running = false;
  bool _saving = false;
  String? _error;

  final _search = TextEditingController();
  final _scroll = ScrollController();
  int _direction = 0; // 0 all, 1 gainers, -1 losers

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _ready => _rules.isNotEmpty && _rules.every((r) => r.isComplete);

  String get _signature =>
      '${_segment.apiValue}|$_logic|${_rules.map((r) => r.summary).join('|')}';

  Map<String, dynamic> get _scope => {
    ..._baseCriteria,
    'segment': _segment.apiValue,
    if (_segment == ScannerSegment.equity) 'exchange': 'NSE',
  };

  /// Fills the builder from one of the user's saved scans.
  Future<void> load(ScannerModel scanner) async {
    try {
      final json =
      await ref.read(scannerBuilderApiProvider).scanner(scanner.id);
      if (!mounted) return;
      final criteria =
      Map<String, dynamic>.from(json['criteria'] as Map? ?? const {});
      final rules = criteria['rules'];
      setState(() {
        _editingId = scanner.id;
        _name = scanner.name;
        _alerts = criteria['alerts_enabled'] == true;
        _segment = scanner.criteria.segment ?? ScannerSegment.equity;
        _rules = rules is List
            ? rules.whereType<Map>().map(_Rule.from).toList()
            : [];
        _preset = '${criteria['preset'] ?? 'custom'}';
        _presetNote = null;
        _logic = criteria['rule_logic'] == 'OR' ? 'OR' : 'AND';
        // Exchange is set again from the market when running or saving.
        _baseCriteria = {...criteria}
          ..removeWhere(
                  (k, _) => _ruleKeys.contains(k) || k == 'exchange');
        _result = null;
        _error = null;
      });
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } catch (e) {
      if (mounted) _toast(_message(e));
    }
  }

  void reset({String? ifEditing}) {
    if (ifEditing != null && ifEditing != _editingId) return;
    setState(() {
      _editingId = null;
      _name = '';
      _alerts = false;
      _baseCriteria = {};
      _rules = [_Rule('change_percent', 'gte', '1')];
      _preset = 'custom';
      _presetNote = null;
      _logic = 'AND';
      _result = null;
      _error = null;
    });
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  void _edit(VoidCallback change) => setState(() {
    change();
    _preset = 'custom';
    _presetNote = null;
  });

  void _applyPreset(Map<String, dynamic> preset) {
    final rules = preset['rules'];
    if (rules is! List) return;
    setState(() {
      _preset = '${preset['id']}';
      _presetNote = preset['description']?.toString();
      _logic = preset['rule_logic'] == 'OR' ? 'OR' : 'AND';
      _rules = rules.whereType<Map>().map(_Rule.from).toList();
    });
  }

  Future<void> _run() async {
    FocusScope.of(context).unfocus();
    final signature = _signature;
    final rules = [..._rules];
    setState(() {
      _running = true;
      _error = null;
    });
    try {
      final result = await ref.read(scannerBuilderApiProvider).preview({
        ..._scope,
        'preset': _preset,
        'rule_logic': _logic,
        'rules': [for (final r in rules) r.toJson()],
      });
      if (!mounted) return;
      setState(() {
        _result = result;
        _resultRules = rules;
        _resultSignature = signature;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final answer = await showModalBottomSheet<(String, bool)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      builder: (_) => _SaveSheet(
          name: _name, alerts: _alerts, updating: _editingId != null),
    );
    if (answer == null || !mounted) return;
    final (name, alerts) = answer;
    setState(() => _saving = true);
    try {
      final id = await ref.read(scannerBuilderApiProvider).save({
        'name': name,
        'criteria': _scope,
        'preset': _preset,
        'rule_logic': _logic,
        'rules': [for (final r in _rules) r.toJson()],
        'schedule_enabled': alerts,
        'schedule_interval_minutes': 15,
        'alerts_enabled': alerts,
      }, id: _editingId);
      if (!mounted) return;
      setState(() {
        _editingId = id ?? _editingId;
        _name = name;
        _alerts = alerts;
      });
      _toast('Scan saved');
      await ref.read(scannerListProvider.notifier).refresh();
    } catch (e) {
      if (mounted) _toast(_message(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<Map<String, dynamic>> get _shown {
    final raw = _result?['results'];
    if (raw is! List) return const [];
    final query = _search.text.trim().toLowerCase();
    return [
      for (final m in raw.whereType<Map>())
        if ('${m['symbol']}'.toLowerCase().contains(query) &&
            (_direction == 0 ||
                ((m['change_percent'] as num?) ?? 0) * _direction > 0))
          Map<String, dynamic>.from(m),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    // Result rows are built only as they scroll into view.
    return ListView.builder(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: shown.length + 1,
      itemBuilder: (context, i) => i == 0
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_editingId != null) _editingBar(),
          _presets(),
          const SizedBox(height: 20),
          _conditions(),
          const SizedBox(height: 16),
          _actions(),
          if (_result != null) _resultHeader(shown.length),
        ],
      )
          : _MatchRow(shown[i - 1], _resultRules, _logic),
    );
  }

  Widget _editingBar() {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Expanded(
          child: Text('Editing “$_name”',
              style:
              AppTypography.titleMedium.copyWith(color: p.textPrimary)),
        ),
        TextButton(
          onPressed: reset,
          style: TextButton.styleFrom(foregroundColor: p.bullishText),
          child: const Text('New scan'),
        ),
      ]),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    final p = context.palette;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: p.surface,
      selectedColor: p.bullish.withValues(alpha: .15),
      side: BorderSide(color: selected ? p.bullish : p.border),
      labelStyle: AppTypography.bodySmall
          .copyWith(color: selected ? p.bullishText : p.textPrimary),
      onSelected: (_) => onTap(),
    );
  }

  Widget _presets() {
    final p = context.palette;
    final presets = ref.watch(scannerPresetsProvider);
    return presets.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, __) => TextButton(
        onPressed: () => ref.invalidate(scannerPresetsProvider),
        child: const Text('Could not load presets. Tap to retry.'),
      ),
      data: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final preset in list)
                _chip('${preset['name']}', _preset == preset['id'],
                        () => _applyPreset(preset)),
            ]),
            if (_presetNote != null) ...[
              const SizedBox(height: 4),
              Text(_presetNote!,
                  style: AppTypography.bodySmall
                      .copyWith(color: p.textSecondary)),
            ],
          ]),
    );
  }

  Widget _conditions() {
    final p = context.palette;
    final fields = ref.watch(scannerFieldsProvider);
    final usable = <String>[
      for (final f in fields.value ?? const <Map<String, dynamic>>[])
        if (f['status'] != 'unavailable' &&
            f['field'] != 'segment' &&
            f['field'] != 'instrument_type')
          '${f['field']}',
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Conditions',
          style: AppTypography.titleMedium.copyWith(color: p.textPrimary)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final s in ScannerSegment.values)
          _chip(s.label, _segment == s, () => setState(() => _segment = s)),
      ]),
      if (_rules.length > 1) ...[
        const SizedBox(height: 4),
        Wrap(spacing: 8, children: [
          _chip('Match all', _logic == 'AND',
                  () => _edit(() => _logic = 'AND')),
          _chip('Match any', _logic == 'OR', () => _edit(() => _logic = 'OR')),
        ]),
      ],
      const SizedBox(height: 8),
      for (final rule in _rules) _ruleCard(rule, usable),
      if (fields.hasError)
        TextButton(
          onPressed: () => ref.invalidate(scannerFieldsProvider),
          child: const Text('Could not load fields. Tap to retry.'),
        ),
      TextButton.icon(
        onPressed: usable.isEmpty || _rules.length >= 8
            ? null
            : () => _edit(() => _rules.add(_Rule(usable.first, 'gte', ''))),
        style: TextButton.styleFrom(foregroundColor: p.bullishText),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add condition'),
      ),
    ]);
  }

  InputDecoration _decoration({String? hint}) {
    final p = context.palette;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: p.border),
    );
    return InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: AppTypography.bodyMedium.copyWith(color: p.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      enabledBorder: border,
      focusedBorder: border.copyWith(
          borderSide: BorderSide(color: p.bullish, width: 1.5)),
    );
  }

  Widget _dropdown(String value, List<String> options,
      Map<String, String> labels, ValueChanged<String> onChanged) {
    final p = context.palette;
    return InputDecorator(
      decoration: _decoration(),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          isExpanded: true,
          dropdownColor: p.surface,
          style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
          // A saved rule may use an option that is no longer offered.
          items: [
            for (final o in {...options, value})
              DropdownMenuItem(value: o, child: Text(labels[o] ?? o)),
          ],
          onChanged: (v) {
            if (v != null && v != value) onChanged(v);
          },
        ),
      ),
    );
  }

  Widget _ruleCard(_Rule rule, List<String> fields) {
    final p = context.palette;
    final isSymbol = rule.field == 'symbol';
    final usesVwap = rule.value == _vwap;
    return Container(
      key: ValueKey(rule.key),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: [
        Row(children: [
          Expanded(
            child: _dropdown(rule.field, fields, _fieldLabels, (v) {
              _edit(() {
                final i = _rules.indexOf(rule);
                _rules[i] =
                    _Rule(v, v == 'symbol' ? 'contains' : 'gte', '');
              });
            }),
          ),
          IconButton(
            tooltip: 'Remove condition',
            icon: Icon(Icons.close_rounded, color: p.textSecondary),
            onPressed: () => _edit(() => _rules.remove(rule)),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: _dropdown(
              rule.operator,
              isSymbol
                  ? const ['contains', 'eq']
                  : const ['gt', 'gte', 'lt', 'lte', 'eq'],
              _operatorLabels,
                  (v) => _edit(() => rule.operator = v),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: usesVwap
                ? InputDecorator(
              decoration: _decoration(),
              child: Text('VWAP',
                  style: AppTypography.bodyMedium
                      .copyWith(color: p.textPrimary)),
            )
                : TextFormField(
              initialValue: rule.value,
              keyboardType: isSymbol
                  ? TextInputType.text
                  : const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
              style: AppTypography.bodyMedium
                  .copyWith(color: p.textPrimary),
              decoration: _decoration(hint: 'Value'),
              onChanged: (v) => _edit(() => rule.value = v),
            ),
          ),
        ]),
        if (rule.field == 'price')
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () =>
                  _edit(() => rule.value = usesVwap ? '' : _vwap),
              style: TextButton.styleFrom(foregroundColor: p.bullishText),
              child: Text(
                  usesVwap ? 'Compare with a number' : 'Compare with VWAP'),
            ),
          ),
      ]),
    );
  }

  Widget _actions() {
    final p = context.palette;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: FilledButton(
            onPressed: _ready && !_running ? _run : null,
            style: FilledButton.styleFrom(
              backgroundColor: p.bullishText,
              foregroundColor: p.surface,
              minimumSize: const Size.fromHeight(48),
            ),
            child: _running
                ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Run scan'),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: _ready && !_saving ? _save : null,
          style: OutlinedButton.styleFrom(
            foregroundColor: p.textPrimary,
            side: BorderSide(color: p.border),
            minimumSize: const Size(96, 48),
          ),
          child: Text(_saving ? 'Saving' : 'Save'),
        ),
      ]),
      if (!_ready)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Fill in every condition to run or save.',
              style:
              AppTypography.bodySmall.copyWith(color: p.textSecondary)),
        ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_error!,
              style: AppTypography.bodySmall.copyWith(color: p.bearishText)),
        ),
    ]);
  }

  Widget _resultHeader(int shownCount) {
    final p = context.palette;
    final result = _result!;
    final summary = result['quote_summary'] as Map? ?? const {};
    final count = result['matched_count'] ?? 0;
    final checked = (summary['candidate_count'] as num?)?.toInt();
    final limit = (summary['limit'] as num?)?.toInt();
    final time = DateTime.tryParse('${result['created_at']}')?.toLocal();
    final status = '${result['data_status'] ?? ''}';
    final muted = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      Row(children: [
        Expanded(
          child: Text('$count ${count == 1 ? 'match' : 'matches'}',
              style:
              AppTypography.titleLarge.copyWith(color: p.textPrimary)),
        ),
        if (status.isNotEmpty)
          Pill(status == 'LIVE' ? 'Live data' : status,
              status == 'LIVE' ? p.bullishText : p.warningText),
      ]),
      if (checked != null)
        Text(
          '$checked instruments checked'
              '${time == null ? '' : ' at ${DateFormat('HH:mm').format(time)}'}',
          style: muted,
        ),
      if (checked != null && limit != null && checked >= limit)
        Text('Only $limit were checked, not the whole market.',
            style: muted.copyWith(color: p.warningText)),
      if (_signature != _resultSignature)
        Text('Conditions changed. Run again to update.',
            style: muted.copyWith(color: p.warningText)),
      const SizedBox(height: 10),
      TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
        decoration: _decoration(hint: 'Search symbol').copyWith(
          prefixIcon: Icon(Icons.search_rounded, color: p.textSecondary),
          enabledBorder: border,
        ),
      ),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        _chip('All', _direction == 0, () => setState(() => _direction = 0)),
        _chip('Gainers', _direction == 1,
                () => setState(() => _direction = 1)),
        _chip('Losers', _direction == -1,
                () => setState(() => _direction = -1)),
      ]),
      if (shownCount == 0)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: Text(
                count == 0
                    ? 'Nothing matched. Try looser conditions.'
                    : 'No matches for this search or filter.',
                style: muted),
          ),
        ),
    ]);
  }
}

class _MatchRow extends StatelessWidget {
  final Map<String, dynamic> m;
  final List<_Rule> rules;
  final String logic;
  const _MatchRow(this.m, this.rules, this.logic);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final number = NumberFormat('#,##0.##', 'en_IN');
    final price = m['ltp'] as num?;
    final change = m['change_percent'] as num?;
    final volume = m['volume'] as num?;
    final conditions = m['matched_conditions'];
    // The server lists conditions in the order they were sent.
    final passed = <String>[
      for (var i = 0; i < rules.length; i++)
        if (logic == 'AND' ||
            (conditions is List &&
                i < conditions.length &&
                (conditions[i] as Map)['matched'] == true))
          rules[i].summary,
    ];
    final small = AppTypography.labelSmall.copyWith(color: p.textSecondary);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration:
      BoxDecoration(border: Border(bottom: BorderSide(color: p.divider))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${m['symbol']}',
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                    color: p.textPrimary, fontWeight: FontWeight.w700)),
            Text(
              [
                if (m['exchange'] != null) '${m['exchange']}',
                if (volume != null)
                  'Vol ${NumberFormat.compact().format(volume)}',
              ].join(', '),
              style: small,
            ),
            if (passed.isNotEmpty)
              Text('✓ ${passed.join('   ✓ ')}',
                  style: small.copyWith(color: p.bullishText)),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (price != null)
            Text('₹${number.format(price)}',
                style:
                AppTypography.bodyMedium.copyWith(color: p.textPrimary)),
          if (change != null)
            Text('${change > 0 ? '+' : ''}${number.format(change)}%',
                style: AppTypography.labelSmall.copyWith(
                    color: change < 0 ? p.bearishText : p.bullishText,
                    fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }
}

class _SaveSheet extends StatefulWidget {
  final String name;
  final bool alerts;
  final bool updating;
  const _SaveSheet(
      {required this.name, required this.alerts, required this.updating});

  @override
  State<_SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<_SaveSheet> {
  late final _name = TextEditingController(text: widget.name);
  late bool _alerts = widget.alerts;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = _name.text.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 +
              MediaQuery.viewInsetsOf(context).bottom +
              MediaQuery.paddingOf(context).bottom),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.updating ? 'Update scan' : 'Save scan',
                style:
                AppTypography.titleMedium.copyWith(color: p.textPrimary)),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: 60,
              onChanged: (_) => setState(() {}),
              style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
              decoration: const InputDecoration(labelText: 'Scan name'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeTrackColor: p.bullish,
              title: Text('Alert me when it matches',
                  style: AppTypography.bodyMedium
                      .copyWith(color: p.textPrimary)),
              subtitle: Text('Checks every 15 minutes',
                  style: AppTypography.bodySmall
                      .copyWith(color: p.textSecondary)),
              value: _alerts,
              onChanged: (v) => setState(() => _alerts = v),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: name.isEmpty
                  ? null
                  : () => Navigator.pop(context, (name, _alerts)),
              style: FilledButton.styleFrom(
                backgroundColor: p.bullishText,
                foregroundColor: p.surface,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(widget.updating ? 'Update' : 'Save'),
            ),
          ]),
    );
  }
}