import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/bold_button.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../providers/scanner_provider.dart';
import '../../../../core/theme/app_colors.dart';

/// Create / Edit Scanner screen (S08) with strictly the 12 API-allowed criteria fields.
class ScannerFormScreen extends ConsumerStatefulWidget {
  final ScannerModel? existing;

  const ScannerFormScreen({super.key, this.existing});

  @override
  ConsumerState<ScannerFormScreen> createState() => _ScannerFormScreenState();
}

class _ScannerFormScreenState extends ConsumerState<ScannerFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameC;
  late final TextEditingController _descC;
  late final TextEditingController _exchangeC;
  late final TextEditingController _instrumentTypesC;
  late final TextEditingController _symbolContainsC;
  late final TextEditingController _underlyingC;
  late final TextEditingController _minPriceC;
  late final TextEditingController _maxPriceC;
  late final TextEditingController _minChangeC;
  late final TextEditingController _maxChangeC;
  late final TextEditingController _minVolumeC;

  ScannerSegment? _segment;
  OptionType? _optionType;
  bool _activeOnly = true;
  bool _saving = false;
  Map<String, String> _fieldErrors = const {};

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final c = e?.criteria;
    _nameC = TextEditingController(text: e?.name ?? '');
    _descC = TextEditingController(text: e?.description ?? '');
    _exchangeC = TextEditingController(text: c?.exchange ?? '');
    _instrumentTypesC =
        TextEditingController(text: c?.instrumentTypes?.join(', ') ?? '');
    _symbolContainsC = TextEditingController(text: c?.symbolContains ?? '');
    _underlyingC = TextEditingController(text: c?.underlyingSymbol ?? '');
    _minPriceC =
        TextEditingController(text: c?.minPrice?.toString() ?? '');
    _maxPriceC =
        TextEditingController(text: c?.maxPrice?.toString() ?? '');
    _minChangeC =
        TextEditingController(text: c?.minChangePercent?.toString() ?? '');
    _maxChangeC =
        TextEditingController(text: c?.maxChangePercent?.toString() ?? '');
    _minVolumeC =
        TextEditingController(text: c?.minVolume?.toString() ?? '');
    _segment = c?.segment;
    _optionType = c?.optionType;
    _activeOnly = c?.activeOnly ?? true;
  }

  @override
  void dispose() {
    for (final c in [
      _nameC,
      _descC,
      _exchangeC,
      _instrumentTypesC,
      _symbolContainsC,
      _underlyingC,
      _minPriceC,
      _maxPriceC,
      _minChangeC,
      _maxChangeC,
      _minVolumeC,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  InputDecoration _decoration(
      BuildContext context,
      String label, {
        String? hint,
        String? fieldKey,
      }) {
    final palette = context.palette;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: fieldKey == null ? null : _fieldErrors[fieldKey],
      filled: true,
      fillColor: palette.elevatedSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: palette.border),
      ),
    );
  }

  double? _parseDouble(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : double.tryParse(t);
  }

  int? _parseInt(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : int.tryParse(t);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final types = _instrumentTypesC.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(30)
        .toList();

    final criteria = ScannerCriteria(
      segment: _segment,
      exchange: _exchangeC.text.trim().isEmpty ? null : _exchangeC.text.trim(),
      instrumentTypes: types.isEmpty ? null : types,
      symbolContains: _symbolContainsC.text.trim().isEmpty
          ? null
          : _symbolContainsC.text.trim(),
      underlyingSymbol: _segment == ScannerSegment.fo &&
          _underlyingC.text.trim().isNotEmpty
          ? _underlyingC.text.trim()
          : null,
      optionType: _segment == ScannerSegment.fo ? _optionType : null,
      minPrice: _parseDouble(_minPriceC),
      maxPrice: _parseDouble(_maxPriceC),
      minChangePercent: _parseDouble(_minChangeC),
      maxChangePercent: _parseDouble(_maxChangeC),
      minVolume: _parseInt(_minVolumeC),
      activeOnly: _activeOnly,
    );

    setState(() {
      _saving = true;
      _fieldErrors = const {};
    });
    try {
      final notifier = ref.read(scannerListProvider.notifier);
      if (_isEdit) {
        await notifier.updateScanner(
          widget.existing!.id,
          name: _nameC.text,
          description: _descC.text,
          criteria: criteria,
        );
      } else {
        await notifier.create(
          name: _nameC.text,
          description: _descC.text,
          criteria: criteria,
        );
      }
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) {
        if (e.fieldErrors.isNotEmpty) {
          setState(() => _fieldErrors = e.fieldErrors);
        }
        TopSnackBar.show(context, e.message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isFo = _segment == ScannerSegment.fo;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          flexibleSpace: const GradientHeaderBackground(),
          backgroundColor: AppColors.transparent,
          foregroundColor: palette.onGradient,
          title: Text(_isEdit ? 'Edit Scanner' : 'Create Scanner'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              BoldCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scanner Details',
                      style: AppTypography.titleMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameC,
                      maxLength: 120,
                      decoration: _decoration(
                        context,
                        'Name *',
                        hint: 'e.g., NIFTY Active Options',
                        fieldKey: 'name',
                      ),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return 'Name is required.';
                        if (t.length > 120) return 'Max 120 characters.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descC,
                      maxLines: 3,
                      maxLength: 2000,
                      decoration: _decoration(
                        context,
                        'Description',
                        hint: 'Optional note about what this scanner tracks',
                        fieldKey: 'description',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              BoldCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Criteria Filters',
                      style: AppTypography.titleMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Only API-supported filter fields are sent.',
                      style: AppTypography.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<ScannerSegment?>(
                      initialValue: _segment,
                      decoration: _decoration(
                        context,
                        'Segment',
                        fieldKey: 'segment',
                      ),
                      dropdownColor: palette.surface,
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Any segment'),
                        ),
                        for (final s in ScannerSegment.values)
                          DropdownMenuItem(value: s, child: Text(s.label)),
                      ],
                      onChanged: (v) => setState(() {
                        _segment = v;
                        if (v != ScannerSegment.fo) _optionType = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _exchangeC,
                      maxLength: 20,
                      decoration: _decoration(
                        context,
                        'Exchange',
                        hint: 'NSE, BSE, NFO, MCX',
                        fieldKey: 'exchange',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _instrumentTypesC,
                      decoration: _decoration(
                        context,
                        'Instrument Types (comma separated, max 30)',
                        hint: 'OPTIDX, OPTSTK, FUTIDX',
                        fieldKey: 'instrument_types',
                      ),
                      validator: (v) {
                        final count = (v ?? '')
                            .split(',')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .length;
                        if (count > 30) return 'Maximum 30 instrument types.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _symbolContainsC,
                      maxLength: 100,
                      decoration: _decoration(
                        context,
                        'Symbol Contains',
                        hint: 'e.g., NIFTY or RELIANCE',
                        fieldKey: 'symbol_contains',
                      ),
                    ),
                    if (isFo) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _underlyingC,
                        maxLength: 100,
                        decoration: _decoration(
                          context,
                          'Underlying Symbol (F&O only)',
                          hint: 'e.g., NIFTY, BANKNIFTY',
                          fieldKey: 'underlying_symbol',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<OptionType?>(
                        initialValue: _optionType,
                        decoration: _decoration(
                          context,
                          'Option Type (F&O only)',
                          fieldKey: 'option_type',
                        ),
                        dropdownColor: palette.surface,
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Any option type'),
                          ),
                          for (final o in OptionType.values)
                            DropdownMenuItem(value: o, child: Text(o.label)),
                        ],
                        onChanged: (v) => setState(() => _optionType = v),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _minPriceC,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _decoration(
                              context,
                              'Min Price',
                              fieldKey: 'min_price',
                            ),
                            validator: (v) {
                              if ((v ?? '').trim().isEmpty) return null;
                              final n = double.tryParse(v!.trim());
                              if (n == null || n < 0) return '>= 0';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _maxPriceC,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _decoration(
                              context,
                              'Max Price',
                              fieldKey: 'max_price',
                            ),
                            validator: (v) {
                              if ((v ?? '').trim().isEmpty) return null;
                              final n = double.tryParse(v!.trim());
                              if (n == null || n < 0) return '>= 0';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _minChangeC,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: _decoration(
                              context,
                              'Min Change %',
                              fieldKey: 'min_change_percent',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _maxChangeC,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: _decoration(
                              context,
                              'Max Change %',
                              fieldKey: 'max_change_percent',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _minVolumeC,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _decoration(
                        context,
                        'Min Volume',
                        hint: 'Whole number >= 0',
                        fieldKey: 'min_volume',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Active instruments only',
                        style: AppTypography.bodyMedium.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                      value: _activeOnly,
                      onChanged: (v) => setState(() => _activeOnly = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              BoldButton(
                text: _isEdit ? 'Save Changes' : 'Create Scanner',
                isLoading: _saving,
                onPressed: _save,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}