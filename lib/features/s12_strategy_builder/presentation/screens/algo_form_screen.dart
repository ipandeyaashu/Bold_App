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
import '../../../../model/algo/algo_models.dart';
import '../../../s08_scanner/providers/scanner_provider.dart';
import '../../providers/algo_provider.dart';
import '../../../../core/theme/app_colors.dart';

/// Create / Edit Algo screen (S12): linked scanner + direction + quantity only.
class AlgoFormScreen extends ConsumerStatefulWidget {
  final AlgoModel? existing;

  const AlgoFormScreen({super.key, this.existing});

  @override
  ConsumerState<AlgoFormScreen> createState() => _AlgoFormScreenState();
}

class _AlgoFormScreenState extends ConsumerState<AlgoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameC;
  late final TextEditingController _descC;
  late final TextEditingController _qtyC;

  String? _scannerId;
  AlgoDirection _direction = AlgoDirection.buy;
  bool _saving = false;
  Map<String, String> _fieldErrors = const {};

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameC = TextEditingController(text: e?.name ?? '');
    _descC = TextEditingController(text: e?.description ?? '');
    _qtyC = TextEditingController(text: '${e?.config.quantity ?? 1}');
    _scannerId = e?.scannerId;
    _direction = e?.config.direction ?? AlgoDirection.buy;
  }

  @override
  void dispose() {
    _nameC.dispose();
    _descC.dispose();
    _qtyC.dispose();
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

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_scannerId == null) return;

    final config = AlgoConfig(
      direction: _direction,
      quantity: int.parse(_qtyC.text.trim()),
    );

    setState(() {
      _saving = true;
      _fieldErrors = const {};
    });
    try {
      final notifier = ref.read(algoListProvider.notifier);
      if (_isEdit) {
        await notifier.updateAlgo(
          widget.existing!.id,
          name: _nameC.text,
          description: _descC.text,
          scannerId: _scannerId,
          config: config,
        );
      } else {
        await notifier.create(
          name: _nameC.text,
          description: _descC.text,
          scannerId: _scannerId!,
          config: config,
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
    final scanners = ref.watch(scannerListProvider).value ?? const [];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          flexibleSpace: const GradientHeaderBackground(),
          backgroundColor: AppColors.transparent,
          foregroundColor: palette.onGradient,
          title: Text(_isEdit ? 'Edit Algo' : 'Create Algo'),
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
                      'Algo Identity',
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
                        hint: 'e.g., NIFTY Call Buyer',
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
                        hint: 'Optional note about this algo',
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
                      'Scanner & Config',
                      style: AppTypography.titleMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'An algo links a saved scanner with a direction and quantity.',
                      style: AppTypography.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: scanners.any((s) => s.id == _scannerId)
                          ? _scannerId
                          : null,
                      decoration: _decoration(
                        context,
                        'Linked Scanner *',
                        fieldKey: 'scanner_id',
                      ),
                      dropdownColor: palette.surface,
                      items: [
                        for (final s in scanners)
                          DropdownMenuItem(value: s.id, child: Text(s.name)),
                      ],
                      onChanged: (v) => setState(() => _scannerId = v),
                      validator: (v) =>
                      v == null ? 'Please select a scanner.' : null,
                    ),
                    const SizedBox(height: 16),
                    Text('Direction', style: AppTypography.labelSmall),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AlgoDirection>(
                        segments: const [
                          ButtonSegment(
                            value: AlgoDirection.buy,
                            label: Text('BUY'),
                          ),
                          ButtonSegment(
                            value: AlgoDirection.sell,
                            label: Text('SELL'),
                          ),
                        ],
                        selected: {_direction},
                        onSelectionChanged: (s) =>
                            setState(() => _direction = s.first),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _qtyC,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _decoration(
                        context,
                        'Quantity (1–100000) *',
                        hint: 'e.g., 1',
                        fieldKey: 'quantity',
                      ),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 1 || n > 100000) {
                          return 'Enter a whole number between 1 and 100000.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              BoldButton(
                text: _isEdit ? 'Save Changes' : 'Create Algo',
                isLoading: _saving,
                onPressed: scanners.isEmpty ? null : _save,
              ),
              if (scanners.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Create a scanner first before adding an algo.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: palette.bearishText,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}