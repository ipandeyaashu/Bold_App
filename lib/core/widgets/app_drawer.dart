import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/s04_dashboard/providers/home_provider.dart';
import '../../navigation/main_tab_provider.dart';
import '../../repository/auth/auth_repository.dart';
import '../../repository/user/user_repository.dart';
import '../network/api_client.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/theme_palette.dart';
import '../theme/theme_provider.dart';
import 'app_dialog.dart';
import 'curved_header.dart';
import 'gradient_background.dart';
import 'top_snackbar.dart';
import 'user_avatar.dart';

/// Side menu opened by the hamburger icon in [CurvedHeader].
class AppDrawer extends ConsumerStatefulWidget {
  const AppDrawer({super.key});

  @override
  ConsumerState<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends ConsumerState<AppDrawer> {
  bool _loggingOut = false;
  bool _appearanceExpanded = false;
  late final DrawerOpenNotifier _drawerOpen;

  // The drawer is only built while it is visible, so these two methods tell
  // the main scaffold when to hide and show the bottom bar.
  @override
  void initState() {
    super.initState();
    _drawerOpen = ref.read(drawerOpenProvider.notifier);
    _setOpen(true);
  }

  @override
  void dispose() {
    _setOpen(false);
    super.dispose();
  }

  /// Providers cannot change during a build, so wait for the frame to end.
  void _setOpen(bool open) {
    final notifier = _drawerOpen;
    WidgetsBinding.instance.addPostFrameCallback((_) => notifier.set(open));
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _logout() async {
    final ok = await AppDialogs.confirm(
      context,
      title: 'Log out?',
      message: 'You will need to log in again to continue.',
      confirmText: 'Log out',
      icon: Icons.logout_rounded,
    );
    if (!ok || !mounted) return;

    // Read before awaiting: the drawer may be closed during the request.
    final auth = ref.read(authRepositoryProvider);
    final navigator = Navigator.of(context);
    setState(() => _loggingOut = true);
    try {
      await auth.logoutFromServer();
    } on ApiException catch (e) {
      if (!e.isUnauthorized) {
        // Stays logged in; the user can retry.
        if (mounted) TopSnackBar.show(context, e.message, isError: true);
        return;
      }
      // Session expired: the app has already opened the login screen.
      if (!auth.isLoggedIn) return;
      await auth.logout();
    } catch (_) {
      if (mounted) {
        TopSnackBar.show(context, 'Could not log out. Please try again.',
            isError: true);
      }
      return;
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
    navigator.pushNamedAndRemoveUntil('/login', (route) => false);
  }

  Future<void> _deleteAccount() async {
    final auth = ref.read(authRepositoryProvider);
    final users = ref.read(userRepositoryProvider);
    final navigator = Navigator.of(context);
    final deleted = await AppDialogs.confirmWithPassword(
      context,
      title: 'Delete account?',
      message: 'This will permanently delete your account and data. '
          'This cannot be undone. Enter your current password to confirm.',
      confirmText: 'Delete',
      onSubmit: (password) async {
        await users.deleteMe(currentPassword: password);
        await auth.logout();
      },
    );
    if (deleted) {
      navigator.pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  void _open(String route) {
    // Taken before pop: this drawer is gone when the screen is closed.
    final container = ProviderScope.containerOf(context, listen: false);
    Navigator.pop(context);
    Navigator.pushNamed(context, route).then((_) {
      // Name, photo or plan may have changed there.
      if (route == '/profile' || route == '/subscription') {
        container.invalidate(homeProvider);
      }
    });
  }

  Widget _item(IconData icon, String label, String route) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(icon),
      title: Text(label),
      onTap: () => _open(route),
    );
  }

  /// Menu entries, always shown A → Z by their label.
  List<Widget> _menu(BuildContext context) {
    final entries = <String, Widget>{
      'Watchlist':
      _item(Icons.visibility_outlined, 'Watchlist', '/watchlist'),
      'Portfolio':
      _item(Icons.pie_chart_outline, 'Portfolio', '/portfolio'),
      'Alerts':
      _item(Icons.notifications_none_rounded, 'Alerts', '/alerts'),
      'Subscription': _item(Icons.workspace_premium_outlined,
          'Subscription', '/subscription'),
      'Profile': _item(Icons.person_outline, 'Profile', '/profile'),
      'Appearance': _buildAppearanceSection(context),
    };
    final labels = entries.keys.toList()..sort();
    return [for (final label in labels) entries[label]!];
  }

  /// Centred photo, name and email, in a header as tall as [CurvedHeader].
  Widget _buildHeader(BuildContext context) {
    final home = ref.watch(homeProvider);
    final user = home.value?.user;
    final name = user?.fullName ?? '';
    final title = name.isNotEmpty
        ? name
        : (home.isLoading ? 'Loading…' : 'Your account');
    final email = user == null
        ? null
        : ref.watch(userEmailProvider(user.id)).value;

    // A plain tap detector: an InkWell would tint the whole header grey.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _open('/profile'),
      child: SizedBox(
        height: CurvedHeader.height,
        child: Stack(
          children: [
            const Positioned.fill(child: GradientHeaderBackground()),
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    16, MediaQuery.paddingOf(context).top + 8, 16, 30),
                // Shrinks instead of overflowing with large system fonts.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 260,
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            UserAvatar(
                              name: name,
                              bytes: user?.imageBytes,
                              url: user?.profileImage,
                              size: 92,
                            ),
                            const Positioned(
                              right: 0,
                              bottom: 0,
                              child: CircleAvatar(
                                radius: 14,
                                backgroundColor: AppColors.white,
                                child: Icon(Icons.edit_outlined,
                                    size: 16, color: AppColors.lightText),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleLarge.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email ?? 'View profile',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyMedium
                              .copyWith(color: AppColors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Curved edge, same as the screen header.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 30, // CurvedHeader strip (28) + 2
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _modeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
    ThemeMode.system => 'Auto',
  };

  Widget _buildAppearanceSection(BuildContext context) {
    final palette = context.palette;
    final currentMode = ref.watch(themeModeProvider);
    final accent = AppColors.accentBlue;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        children: [
          Material(
            color: _appearanceExpanded
                ? accent.withValues(alpha: 0.08)
                : AppColors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () =>
                  setState(() => _appearanceExpanded = !_appearanceExpanded),
              child: Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Icon(Icons.palette_outlined,
                        color: palette.textPrimary, size: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Appearance',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            _modeLabel(currentMode),
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _appearanceExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: palette.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_appearanceExpanded) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                children: [
                  _appearanceOption(
                    context: context,
                    icon: Icons.light_mode_outlined,
                    label: 'Light',
                    mode: ThemeMode.light,
                    selected: currentMode == ThemeMode.light,
                  ),
                  _appearanceOption(
                    context: context,
                    icon: Icons.dark_mode_outlined,
                    label: 'Dark',
                    mode: ThemeMode.dark,
                    selected: currentMode == ThemeMode.dark,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Divider(height: 1, color: palette.divider),
                  ),
                  _appearanceOption(
                    context: context,
                    icon: Icons.settings_outlined,
                    label: 'Auto',
                    subtitle: 'Follow device appearance',
                    mode: ThemeMode.system,
                    selected: currentMode == ThemeMode.system,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _appearanceOption({
    required BuildContext context,
    required IconData icon,
    required String label,
    String? subtitle,
    required ThemeMode mode,
    required bool selected,
  }) {
    final palette = context.palette;
    const accent = AppColors.accentBlue;

    return Material(
      color: selected ? accent.withValues(alpha: 0.10) : AppColors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          ref.read(themeModeProvider.notifier).setThemeMode(mode);
          setState(() => _appearanceExpanded = false);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: palette.textPrimary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14.5,
                        fontWeight:
                        selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_rounded, color: accent, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      clipBehavior: Clip.antiAlias,
      backgroundColor: context.palette.surface,
      child: SafeArea(
        top: false, // the header paints behind the status bar
        child: Column(
          children: [
            Expanded(
              // The header scrolls with the menu on short (landscape) screens.
              child: ListView(
                padding: const EdgeInsets.only(bottom: 8),
                children: [_buildHeader(context), ..._menu(context)],
              ),
            ),
            Divider(color: context.palette.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: _loggingOut ? null : _logout,
                    icon: const Icon(Icons.logout_rounded, size: 20),
                    label: Text(_loggingOut ? 'Logging out…' : 'Log out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.palette.textPrimary,
                      side: BorderSide(color: context.palette.textSecondary),
                      minimumSize: const Size.fromHeight(46),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _loggingOut ? null : _deleteAccount,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    label: const Text('Delete Account'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.palette.bearishText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}