import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/utils/profile_image.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../helper/logger/app_logger.dart';
import '../../../../model/subscription/user_subscription.dart';
import '../../../../model/user/user_profile.dart';
import '../../../s19_billing/providers/subscription_provider.dart';
import '../../providers/profile_provider.dart';
import '../../../s22_kyc/presentation/screens/kyc_screens.dart';
import '../../../../core/theme/app_text.dart';


class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameC = TextEditingController();
  final _emailC = TextEditingController();
  final _ageC = TextEditingController();
  final _phoneC = TextEditingController();

  final _picker = ImagePicker();

  /// Newly picked photo (already compressed to 80% JPEG quality).
  /// Shown instantly and sent as base64 on Save.
  Uint8List? _pickedImage;

  /// Photo already saved on the server, decoded once (it comes back as a
  /// base64 data URI, which Image.network cannot show).
  Uint8List? _savedImage;

  bool _saving = false;

  /// false → details are read-only; true → the user is editing them.
  bool _editing = false;

  // ── Preferences (from /users/me → preferences) ────────────────────────────
  // Same choices as the Workspace Setup screen.
  static const _exchangeOptions = ['NSE', 'BSE'];
  static const _segmentOptions = ['Cash', 'Futures', 'Options'];
  static const _watchlistOptions = [
    'Nifty 50',
    'Bank Nifty',
    'Sensex',
    'My Watchlist',
  ];
  static const _timeframeOptions = ['1m', '5m', '15m', '1h', '1D'];

  Set<String> _exchanges = {};
  Set<String> _segments = {};
  Set<String> _watchlists = {};
  String _timeframe = '15m';
  bool _priceAlerts = true;
  bool _signalAlerts = true;
  bool _orderAlerts = true;

  @override
  void initState() {
    super.initState();
    // Fill the form whenever fresh data arrives (first load + after save).
    ref.listenManual<AsyncValue<UserProfile>>(
      profileProvider,
          (_, next) => next.whenData(_fill),
      fireImmediately: true,
    );
    for (final c in [_nameC, _ageC, _phoneC]) {
      c.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    for (final c in [_nameC, _emailC, _ageC, _phoneC]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _fill(UserProfile p) {
    _nameC.text = p.fullName;
    _emailC.text = p.email;
    _ageC.text = p.age?.toString() ?? '';
    _phoneC.text = p.mobile ?? '';
    _savedImage = ProfileImage.decode(p.profileImage);

    final pr = p.preferences;
    _exchanges = pr.exchanges.toSet();
    _segments = pr.segments.toSet();
    _watchlists = pr.watchlists.toSet();
    _timeframe = pr.defaultTimeframe;
    _priceAlerts = pr.alerts['price'] ?? true;
    _signalAlerts = pr.alerts['signal'] ?? true;
    _orderAlerts = pr.alerts['order'] ?? true;
  }

  bool _isDirty(UserProfile p) =>
      _nameC.text.trim() != p.fullName ||
          _ageC.text.trim() != (p.age?.toString() ?? '') ||
          _phoneC.text.trim() != (p.mobile ?? '') ||
          _pickedImage != null ||
          _prefsDirty(p);

  /// True when a preference differs from what the server has.
  bool _prefsDirty(UserProfile p) {
    final pr = p.preferences;
    bool same(Set<String> a, List<String> b) =>
        a.length == b.toSet().length && a.containsAll(b);
    return !same(_exchanges, pr.exchanges) ||
        !same(_segments, pr.segments) ||
        !same(_watchlists, pr.watchlists) ||
        _timeframe != pr.defaultTimeframe ||
        _priceAlerts != (pr.alerts['price'] ?? true) ||
        _signalAlerts != (pr.alerts['signal'] ?? true) ||
        _orderAlerts != (pr.alerts['order'] ?? true);
  }

  /// The full preferences object to send: loaded values with the edited ones
  /// on top (unknown keys, e.g. market / timezone, are kept as they are).
  UserPreferences? _preferencesToSave(UserProfile? p) {
    if (p == null) return null;
    return p.preferences.copyWith(
      exchanges: _ordered(_exchangeOptions, _exchanges),
      segments: _ordered(_segmentOptions, _segments),
      watchlists: _ordered(_watchlistOptions, _watchlists),
      defaultTimeframe: _timeframe,
      alerts: {
        ...p.preferences.alerts,
        'price': _priceAlerts,
        'signal': _signalAlerts,
        'order': _orderAlerts,
      },
      notificationsEnabled: _priceAlerts || _signalAlerts || _orderAlerts,
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  String? _validate() {
    if (_nameC.text.trim().length < 2) return 'Enter your full name.';
    final age = int.tryParse(_ageC.text.trim());
    if (age == null || age < 18 || age > 120) {
      return 'Age must be between 18 and 120.';
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_phoneC.text.trim())) {
      return 'Enter a valid 10-digit mobile number.';
    }
    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final error = _validate();
    if (error != null) {
      _snack(error);
      return;
    }
    final current = ref.read(profileProvider).value;
    // Only checked when the preferences were changed, so an older account
    // with empty preferences can still update its name or photo.
    if (current != null &&
        _prefsDirty(current) &&
        (_exchanges.isEmpty || _segments.isEmpty)) {
      _snack('Select at least one exchange and one segment.');
      return;
    }
    setState(() => _saving = true);
    try {
      final image = _pickedImage;
      await ref.read(profileProvider.notifier).save(
        fullName: _nameC.text.trim(),
        age: int.parse(_ageC.text.trim()),
        mobile: _phoneC.text.trim(),
        profileImageBase64: image == null ? null : ProfileImage.toDataUri(image),
        preferences: _preferencesToSave(current),
      );
      if (!mounted) return;
      if (image != null) {
        // The server keeps the same image URL, so drop the cached old picture.
        PaintingBinding.instance.imageCache
          ..clear()
          ..clearLiveImages();
        setState(() => _pickedImage = null);
      }
      setState(() => _editing = false);
      _snack('Profile updated.');
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) return _sessionExpired(e.message);
      _snack(e.message);
    } catch (e, st) {
      AppLogger.e('Profile: save failed', error: e, stackTrace: st);
      if (mounted) _snack('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _startEditing() => setState(() => _editing = true);

  /// Opens the plans screen (only [segment]'s plans when given, e.g. 'EQUITY');
  /// the subscription card reloads when the user comes back (they may have
  /// subscribed).
  Future<void> _openPlans([String? segment]) async {
    await Navigator.pushNamed(context, '/subscription', arguments: segment);
    if (mounted) ref.invalidate(mySubscriptionsProvider);
  }

  /// Leaves edit mode and puts back what is saved on the server.
  void _cancelEditing(UserProfile p) {
    FocusScope.of(context).unfocus();
    _fill(p);
    setState(() {
      _editing = false;
      _pickedImage = null;
    });
  }

  // ── Profile photo ─────────────────────────────────────────────────────────

  static const int _maxImageBytes = 5 * 1024 * 1024;

  void _showPhotoOptions() {
    final palette = context.palette;
    final labelStyle = TextStyle(color: palette.textPrimary, fontSize: 15);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.photo_library_outlined,
                  color: palette.textPrimary),
              title: Text('Choose from gallery', style: labelStyle),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined,
                  color: palette.textPrimary),
              title: Text('Take a photo', style: labelStyle),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// Picks a photo, then re-encodes it as a small JPEG (80%, EXIF removed).
  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 80, // 80% compression quality
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (file == null) return; // cancelled
      final bytes = await ProfileImage.compress(await file.readAsBytes());
      if (!mounted) return;
      if (bytes.length > _maxImageBytes) {
        _snack('That photo is too large. Please pick a smaller one.');
        return;
      }
      setState(() => _pickedImage = bytes);
    } catch (e, st) {
      AppLogger.e('Profile: image pick failed', error: e, stackTrace: st);
      if (mounted) _snack('Could not open the photo. Check app permissions.');
    }
  }

  Future<void> _sessionExpired(String message) async {
    await ref.read(profileProvider.notifier).clearSession();
    if (!mounted) return;
    _snack(message);
    _goToLogin();
  }

  void _goToLogin() {
    // Not current → the app already opened the login screen.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  static const double _avatarSize = 120;

  /// Centre of the photo sits on the curved edge of the header.
  static const double _avatarTop = CurvedHeader.height - 28 - _avatarSize / 2;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final palette = context.palette;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Stack(
          children: [
            Column(
              children: [
                // Same header as the other screens, without the bell.
                CurvedHeader(
                  title: 'Your Profile',
                  showBell: false,
                  onBack: () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: Padding(
                    // Space for the lower half of the photo.
                    padding: const EdgeInsets.only(
                      top: _avatarTop + _avatarSize - CurvedHeader.height + 24,
                    ),
                    child: profile.when(
                      data: _buildForm,
                      loading: () => Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.textPrimary,
                        ),
                      ),
                      error: (e, _) => _buildError(e),
                    ),
                  ),
                ),
              ],
            ),
            // Photo overlapping the header and the page.
            Positioned(
              top: _avatarTop,
              left: 0,
              right: 0,
              child: Center(
                child: _Avatar(
                  size: _avatarSize,
                  initial: profile.value?.initial ?? '?',
                  imageUrl: _savedImage == null &&
                      profile.value?.hasProfileImage == true
                      ? profile.value!.profileImage
                      : null,
                  savedImage: _savedImage,
                  pickedImage: _pickedImage,
                  // The camera badge only appears while editing.
                  onEdit: _editing && profile.hasValue && !_saving
                      ? _showPhotoOptions
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(UserProfile p) {
    final canSave = _isDirty(p) && !_saving;
    final editing = _editing;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 34),
            child: Column(
              children: [
                KycSection(userId: p.id),
                const SizedBox(height: 16),
                _field(
                  icon: Icons.person_outline_rounded,
                  controller: _nameC,
                  keyboardType: TextInputType.name,
                  capitalization: TextCapitalization.words,
                  formatters: [LengthLimitingTextInputFormatter(60)],
                ),
                _field(
                  icon: Icons.mail_outline_rounded,
                  controller: _emailC,
                  keyboardType: TextInputType.emailAddress,
                  readOnly: true, // email is the account identity
                  editable: false,
                ),
                _field(
                  icon: Icons.cake_outlined,
                  controller: _ageC,
                  keyboardType: TextInputType.number,
                  formatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                ),
                _field(
                  icon: Icons.call_outlined,
                  controller: _phoneC,
                  keyboardType: TextInputType.phone,
                  formatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  last: true,
                ),
                const SizedBox(height: 28),
                // Fills the space between the details and the button.
                _SubscriptionSection(onOpenPlans: _openPlans),
                const SizedBox(height: 28),
                _buildPreferences(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(34, 8, 34, 0),
          child: editing
              ? Column(
            children: [
              _PillButton(
                text: 'Save Details',
                enabled: canSave,
                loading: _saving,
                onTap: _save,
              ),
              const SizedBox(height: 12),
              // Same pill as Save Details, in red.
              _PillButton(
                text: 'Cancel',
                enabled: !_saving,
                loading: false,
                activeColor: AppColors.lossRed.withValues(alpha: .8),
                onTap: () => _cancelEditing(p),
              ),
            ],
          )
              : _PillButton(
            text: 'Edit Profile',
            enabled: true,
            loading: false,
            onTap: _startEditing,
          ),
        ),
        SizedBox(height: 32 + MediaQuery.of(context).padding.bottom),
      ],
    );
  }

  // ── My Preferences ────────────────────────────────────────────────────────

  /// Chosen values in the order of [base] (unknown saved values go last).
  List<String> _ordered(List<String> base, Set<String> selected) => [
    ...base.where(selected.contains),
    ...selected.where((v) => !base.contains(v)),
  ];

  Widget _buildPreferences() {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        context.reusableText(
          text: 'My Preferences',
          role: AppTextRole.body,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
        const SizedBox(height: 12),
        if (_editing) _preferencesEditor() else _preferencesSummary(),
      ],
    );
  }

  /// View mode: one compact pill per preference, same look as the details.
  Widget _preferencesSummary() {
    String join(List<String> v) => v.isEmpty ? 'Not set' : v.join(', ');
    final alerts = [
      if (_priceAlerts) 'Price',
      if (_signalAlerts) 'Signals',
      if (_orderAlerts) 'Orders',
    ];
    const gap = SizedBox(height: 10);
    return Column(
      children: [
        _prefRow(Icons.account_balance_outlined, 'Exchanges',
            join(_ordered(_exchangeOptions, _exchanges))),
        gap,
        _prefRow(Icons.donut_small_outlined, 'Segments',
            join(_ordered(_segmentOptions, _segments))),
        gap,
        _prefRow(Icons.star_border_rounded, 'Watchlists',
            join(_ordered(_watchlistOptions, _watchlists))),
        gap,
        _prefRow(Icons.schedule_rounded, 'Timeframe', _timeframe),
        gap,
        _prefRow(Icons.notifications_none_rounded, 'Alerts',
            alerts.isEmpty ? 'All off' : alerts.join(', ')),
      ],
    );
  }

  /// Outlined pill: icon, thin divider, label and the value on the right.
  Widget _prefRow(IconData icon, String label, String value) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: palette.border, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: palette.textPrimary),
          Container(
            width: 1,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: palette.divider,
          ),
          context.reusableText(
            text: label,
            role: AppTextRole.body,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: palette.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: context.reusableText(
              text: value,
              role: AppTextRole.body,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  /// Edit mode: selectable chips and switches.
  Widget _preferencesEditor() {
    final palette = context.palette;
    final canEdit = !_saving;

    Widget label(String text, {bool first = false}) => Padding(
      padding: EdgeInsets.only(top: first ? 0 : 14, bottom: 8),
      child: context.reusableText(
        text: text,
        role: AppTextRole.body,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: palette.textSecondary,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label('Exchanges', first: true),
        _multiChips(_exchangeOptions, _exchanges, canEdit),
        label('Segments'),
        _multiChips(_segmentOptions, _segments, canEdit),
        label('Watchlists'),
        _multiChips(_watchlistOptions, _watchlists, canEdit),
        label('Default timeframe'),
        _timeframeChips(canEdit),
        label('Alerts'),
        _alertRow('Price alerts', _priceAlerts, canEdit,
                (v) => setState(() => _priceAlerts = v)),
        _alertRow('Strategy signals', _signalAlerts, canEdit,
                (v) => setState(() => _signalAlerts = v)),
        _alertRow('Paper order updates', _orderAlerts, canEdit,
                (v) => setState(() => _orderAlerts = v)),
      ],
    );
  }

  /// Every option, tappable (a saved value that is not in [base] is kept so
  /// it is never lost).
  Widget _multiChips(List<String> base, Set<String> selected, bool canEdit) {
    final options = [...base, ...selected.where((v) => !base.contains(v))];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          _prefChip(
            o,
            selected.contains(o),
            canEdit
                ? () => setState(() {
              selected.contains(o) ? selected.remove(o) : selected.add(o);
            })
                : null,
          ),
      ],
    );
  }

  Widget _timeframeChips(bool canEdit) {
    final options = [
      ..._timeframeOptions,
      if (!_timeframeOptions.contains(_timeframe)) _timeframe,
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          _prefChip(
            o,
            o == _timeframe,
            canEdit ? () => setState(() => _timeframe = o) : null,
          ),
      ],
    );
  }

  Widget _prefChip(String text, bool selected, VoidCallback? onTap) {
    final palette = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? palette.textPrimary : palette.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? palette.textPrimary : palette.border,
            width: 1.2,
          ),
        ),
        child: context.reusableText(
          text: text,
          role: AppTextRole.body,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: selected ? palette.surface : palette.textPrimary,
        ),
      ),
    );
  }

  Widget _alertRow(
      String label,
      bool value,
      bool canEdit,
      ValueChanged<bool> onSet,
      ) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: context.reusableText(
              text: label,
              role: AppTextRole.body,
              fontSize: 14.5,
              fontWeight: FontWeight.w400,
              color: context.palette.textPrimary,
            ),
          ),
          Switch(value: value, onChanged: canEdit ? onSet : null),
        ],
      ),
    );
  }

  Widget _buildError(Object error) {
    final unauthorized = error is ApiException && error.isUnauthorized;
    final message = error is ApiException
        ? error.message
        : 'Could not load your profile.';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 34),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          context.reusableText(
            text: message,
            role: AppTextRole.body,
            fontWeight: FontWeight.w400,
            fontSize: 15,
            color: context.palette.textSecondary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          _PillButton(
            text: unauthorized ? 'Log in again' : 'Retry',
            enabled: true,
            loading: false,
            onTap: unauthorized
                ? () => _sessionExpired(message)
                : () => ref.invalidate(profileProvider),
          ),
        ],
      ),
    );
  }

  /// Outlined pill: icon, thin divider, text.
  Widget _field({
    required IconData icon,
    required TextEditingController controller,
    required TextInputType keyboardType,
    List<TextInputFormatter>? formatters,
    TextCapitalization capitalization = TextCapitalization.none,
    bool readOnly = false,
    bool editable = true, // false: never editable (email)
    bool last = false,
  }) {
    final canEdit = _editing && editable && !readOnly;
    final palette = context.palette;
    final textStyle = appTs(
      role: AppTextRole.body,
      fontSize: 15,
      letterSpacing: 0.4,
      color: palette.textPrimary,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(40),
          // A darker outline shows which fields can be changed.
          border: Border.all(
            color: canEdit ? palette.textPrimary : palette.border,
            width: canEdit ? 1.4 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: palette.textPrimary),
            Container(
              width: 1,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 9),
              color: palette.divider,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                readOnly: !canEdit,
                showCursor: canEdit,
                enableInteractiveSelection: canEdit,
                keyboardType: keyboardType,
                textInputAction:
                last ? TextInputAction.done : TextInputAction.next,
                textCapitalization: capitalization,
                textAlignVertical: TextAlignVertical.center,
                autocorrect: false,
                cursorColor: palette.textPrimary,
                inputFormatters: formatters,
                style: textStyle,
                decoration: const InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// My Subscription (GET /subscriptions/me via [mySubscriptionsProvider])
// -----------------------------------------------------------------------------

class _SubscriptionSection extends ConsumerWidget {
  /// Opens the plans screen; [segment] is null for "all plans".
  final void Function(String? segment) onOpenPlans;
  const _SubscriptionSection({required this.onOpenPlans});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final subs = ref.watch(mySubscriptionsProvider);

    Widget title = context.reusableText(
      text: 'My Subscription',
      role: AppTextRole.body,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: palette.textPrimary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: 12),
        subs.when(
          loading: () => const SizedBox(
            height: 64,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          error: (e, _) => _Message(
            text: e is ApiException
                ? e.message
                : 'Could not load your subscription.',
            action: 'Retry',
            onAction: () => ref.invalidate(mySubscriptionsProvider),
          ),
          data: (all) {
            final shown = all
                .where((s) => s.isActiveNow || s.isPending)
                .toList()
              ..sort((a, b) => (a.expiresAt ?? DateTime(9999))
                  .compareTo(b.expiresAt ?? DateTime(9999)));
            if (shown.isEmpty) {
              return _Message(
                text: 'No active plan. Subscribe to unlock live calls.',
                action: 'View plans',
                onAction: () => onOpenPlans(null),
              );
            }
            return Column(
              children: [
                for (int i = 0; i < shown.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _SubscriptionCard(
                    sub: shown[i],
                    // Tap → the plans of this card's segment (renew / upgrade).
                    onTap: () {
                      final seg = shown[i].plan?.segmentCode.toUpperCase();
                      onOpenPlans(seg == null || seg.isEmpty ? null : seg);
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// One plan: segment chip, plan name, valid-till date and status.
class _SubscriptionCard extends StatelessWidget {
  final UserSubscription sub;
  final VoidCallback onTap;
  const _SubscriptionCard({required this.sub, required this.onTap});

  static final DateFormat _date = DateFormat('d MMM y');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final plan = sub.plan;
    final end = sub.expiresAt?.toLocal();

    String detail;
    if (sub.isPending) {
      detail = 'Payment pending';
    } else if (end == null) {
      detail = 'Active';
    } else {
      final days = end.difference(DateTime.now()).inDays;
      detail = 'Valid till ${_date.format(end)}'
          '${days >= 0 && days <= 30 ? ' · $days days left' : ''}';
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border, width: 1.2),
        ),
        child: Row(
          children: [
            if (plan != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: palette.textPrimary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: context.reusableText(
                  text: plan.segment,
                  role: AppTextRole.body,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.surface,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  context.reusableText(
                    text: plan?.name ?? 'Subscription',
                    role: AppTextRole.body,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                  const SizedBox(height: 2),
                  context.reusableText(
                    text: detail,
                    role: AppTextRole.body,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: palette.textSecondary,
                  ),
                ],
              ),
            ),
            context.reusableText(
              text: sub.isPending ? 'Pending' : 'Active',
              role: AppTextRole.body,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: sub.isPending ? palette.warningText : palette.bullishText,
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Short message with a text button (empty and error states).
class _Message extends StatelessWidget {
  final String text;
  final String action;
  final VoidCallback onAction;
  const _Message({
    required this.text,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border, width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: context.reusableText(
              text: text,
              role: AppTextRole.body,
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              color: palette.textSecondary,
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: context.reusableText(
              text: action,
              role: AppTextRole.body,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Avatar: gradient ring + profile picture, or the initial of the name
// -----------------------------------------------------------------------------

class _Avatar extends StatelessWidget {
  final double size;
  final String initial;
  final String? imageUrl;
  final Uint8List? savedImage;
  final Uint8List? pickedImage;
  final VoidCallback? onEdit;

  const _Avatar({
    required this.size,
    required this.initial,
    this.imageUrl,
    this.savedImage,
    this.pickedImage,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initialWidget = Center(
      child: context.reusableText(
        text: initial,
        role: AppTextRole.body,
        fontSize: size * 0.4,
        fontWeight: FontWeight.w700,
        color: palette.textPrimary,
      ),
    );

    final memoryImage = pickedImage ?? savedImage;
    final inner = memoryImage != null
        ? ClipOval(
      child: Image.memory(
        memoryImage,
        gaplessPlayback: true,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      ),
    )
        : imageUrl == null
        ? initialWidget
        : ClipOval(
      child: Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        // Fall back to the initial while loading and when the image fails.
        loadingBuilder: (context, child, progress) =>
        progress == null ? child : initialWidget,
        errorBuilder: (context, error, stackTrace) => initialWidget,
      ),
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: AppColors.cardSweepColors,
                stops: AppColors.cardSweepStops,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surface,
              ),
              child: inner,
            ),
          ),
          // Camera badge (bottom right) – shown only while editing.
          if (onEdit != null)
            Positioned(
              right: 2,
              bottom: 2,
              child: GestureDetector(
                onTap: onEdit,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.textPrimary,
                    border: Border.all(color: palette.background, width: 2),
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 16,
                    color: palette.surface,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Pill button (grey when disabled, dark when enabled)
// -----------------------------------------------------------------------------

class _PillButton extends StatelessWidget {
  final String text;
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;

  /// Fill colour when active; null → the default dark pill. A coloured pill
  /// fades to the same colour at low opacity while disabled.
  final Color? activeColor;

  const _PillButton({
    required this.text,
    required this.enabled,
    required this.loading,
    required this.onTap,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final active = enabled || loading;
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: Material(
        color: active
            ? (activeColor ?? palette.textPrimary)
            : (activeColor?.withAlpha(70) ?? palette.elevatedSurface),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled && !loading ? onTap : null,
          child: Center(
            child: loading
                ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.surface,
              ),
            )
                : context.reusableText(
              text: text,
              role: AppTextRole.body,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: active
                  ? (activeColor != null ? AppColors.white : palette.surface)
                  : (activeColor != null
                  ? AppColors.white70
                  : palette.textDisabled),
            ),
          ),
        ),
      ),
    );
  }
}