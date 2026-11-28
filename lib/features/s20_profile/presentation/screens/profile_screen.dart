import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/profile_image.dart';
import '../../../../helper/logger/app_logger.dart';
import '../../../../model/user/user_profile.dart';
import '../../providers/profile_provider.dart';
import '../../../../core/theme/app_text.dart';

/// S20 — "Your Profile"
///
/// Data comes from GET /api/v1/users/me ([profileProvider]).
/// Avatar shows the profile picture, or the first letter of the name when the
/// picture is missing / fails to load.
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
  }

  bool _isDirty(UserProfile p) =>
      _nameC.text.trim() != p.fullName ||
          _ageC.text.trim() != (p.age?.toString() ?? '') ||
          _phoneC.text.trim() != (p.mobile ?? '') ||
          _pickedImage != null;

  // ── Actions ───────────────────────────────────────────────────────────────

  String? _validate() {
    if (_nameC.text.trim().length < 2) return 'Enter your full name.';
    final age = int.tryParse(_ageC.text.trim());
    if (age == null || age < 1 || age > 120) return 'Enter a valid age.';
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
    setState(() => _saving = true);
    try {
      final image = _pickedImage;
      await ref.read(profileProvider.notifier).save(
        fullName: _nameC.text.trim(),
        age: int.parse(_ageC.text.trim()),
        mobile: _phoneC.text.trim(),
        profileImageBase64: image == null ? null : ProfileImage.toDataUri(image),
      );
      if (!mounted) return;
      if (image != null) {
        // The server keeps the same image URL, so drop the cached old picture.
        PaintingBinding.instance.imageCache
          ..clear()
          ..clearLiveImages();
        setState(() => _pickedImage = null);
      }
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

  // ── Profile photo ─────────────────────────────────────────────────────────

  static const int _maxImageBytes = 5 * 1024 * 1024;

  void _showPhotoOptions() {
    const labelStyle = TextStyle(color: AppColors.lightText, fontSize: 15);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppColors.lightText),
              title: const Text('Choose from gallery', style: labelStyle),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined,
                  color: AppColors.lightText),
              title: const Text('Take a photo', style: labelStyle),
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

  Future<void> _logout() async {
    final ok = await _confirm(
      title: 'Log out?',
      message: 'You will need to log in again to continue.',
      action: 'Log out',
    );
    if (ok != true) return;

    setState(() => _saving = true); // blocks double taps while the API runs
    await ref.read(profileProvider.notifier).logout();
    AppLogger.i('User logged out');
    _goToLogin();
  }

  Future<void> _deleteAccount() async {
    final ok = await _confirm(
      title: 'Delete account?',
      message:
      'This will permanently delete your account and data. This cannot be undone.',
      action: 'Delete',
      destructive: true,
    );
    if (ok != true) return;

    setState(() => _saving = true);
    try {
      await ref.read(profileProvider.notifier).deleteAccount();
      if (!mounted) return;
      _goToLogin();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) return _sessionExpired(e.message);
      _snack(e.message);
    } catch (e, st) {
      AppLogger.e('Profile: delete failed', error: e, stackTrace: st);
      if (mounted) _snack('Could not delete your account. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sessionExpired(String message) async {
    await ref.read(profileProvider.notifier).clearSession();
    if (!mounted) return;
    _snack(message);
    _goToLogin();
  }

  void _goToLogin() {
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String action,
    bool destructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              action,
              style: destructive
                  ? const TextStyle(color: AppColors.bearishLoss)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  static const double _avatarSize = 88;
  static const double _avatarTop = 36; // below the header
  static const double _sheetTop = 72; // below the header

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.cardDark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.cardDark,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Stack(
                  children: [
                    // White sheet with rounded top corners.
                    Positioned.fill(
                      top: _sheetTop,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: AppColors.white,
                          borderRadius:
                          BorderRadius.vertical(top: Radius.circular(36)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: _avatarTop + _avatarSize - _sheetTop + 35,
                          ),
                          child: profile.when(
                            data: _buildForm,
                            loading: () => const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.lightText,
                              ),
                            ),
                            error: (e, _) => _buildError(e),
                          ),
                        ),
                      ),
                    ),
                    // Avatar overlapping the sheet.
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
                          onEdit: profile.hasValue && !_saving
                              ? _showPhotoOptions
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: AppColors.white,
              ),
            ),
          ),
          context.reusableText(
            text: 'Your Profile',
            role: AppTextRole.body,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildForm(UserProfile p) {
    final canSave = _isDirty(p) && !_saving;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 34),
            child: Column(
              children: [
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
                const SizedBox(height: 24),
                _buildLinks(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(34, 8, 34, 0),
          child: _PillButton(
            text: 'Save Details',
            enabled: canSave,
            loading: _saving,
            onTap: _save,
          ),
        ),
        SizedBox(height: 40 + MediaQuery.of(context).padding.bottom),
      ],
    );
  }

  /// "Delete Account  |  Log out"
  Widget _buildLinks() {
    final style = appTs(
      role: AppTextRole.body,
      fontSize: 15,
      letterSpacing: 0.4,
      color: AppColors.lightText,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.lightText,
    );

    Widget link(String text, VoidCallback onTap) => InkWell(
      onTap: _saving ? null : onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Text(text, style: style),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        link('Delete Account', _deleteAccount),
        Container(
          width: 1,
          height: 14,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: AppColors.inputDivider,
        ),
        link('Log out', _logout),
      ],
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
            color: AppColors.lightTextSoft,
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
          const SizedBox(height: 16),
          InkWell(
            onTap: _logout,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: context.reusableText(
                text: 'Log out',
                role: AppTextRole.body,
                fontWeight: FontWeight.w400,
                fontSize: 15,
                letterSpacing: 0.4,
                color: AppColors.lightText,
                decoration: TextDecoration.underline,
              ),
            ),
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
    bool last = false,
  }) {
    final textStyle = appTs(
      role: AppTextRole.body,
      fontSize: 15,
      letterSpacing: 0.4,
      color: AppColors.lightText,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: AppColors.lightTextSoft, width: 1.2),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.lightText),
            Container(
              width: 1,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 9),
              color: AppColors.inputDivider,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                keyboardType: keyboardType,
                textInputAction:
                last ? TextInputAction.done : TextInputAction.next,
                textCapitalization: capitalization,
                textAlignVertical: TextAlignVertical.center,
                autocorrect: false,
                cursorColor: AppColors.lightText,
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
    final initialWidget = Center(
      child: context.reusableText(
        text: initial,
        role: AppTextRole.body,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        color: AppColors.lightText,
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
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white,
              ),
              child: inner,
            ),
          ),
          // Edit (pencil) badge on the right edge of the ring.
          Positioned(
            right: -2,
            top: size / 2 - 10,
            child: GestureDetector(
              onTap: onEdit,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.lightText,
                ),
                child: const Icon(
                  Icons.edit_outlined,
                  size: 11,
                  color: AppColors.white,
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

  const _PillButton({
    required this.text,
    required this.enabled,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: Material(
        color: enabled || loading
            ? AppColors.buttonEnabled
            : AppColors.buttonDisabled,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled && !loading ? onTap : null,
          child: Center(
            child: loading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.white,
              ),
            )
                : context.reusableText(
              text: text,
              role: AppTextRole.body,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
        ),
      ),
    );
  }
}