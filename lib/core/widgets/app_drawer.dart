import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../repository/auth/auth_repository.dart';
import '../../repository/user/user_repository.dart';
import '../network/api_client.dart';
import '../theme/app_colors.dart';
import '../theme/theme_palette.dart';
import '../theme/theme_provider.dart';
import 'app_dialog.dart';
import 'top_snackbar.dart';

/// Side menu opened by the hamburger icon in [CurvedHeader].
class AppDrawer extends ConsumerStatefulWidget {
  const AppDrawer({super.key});

  @override
  ConsumerState<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends ConsumerState<AppDrawer> {
  bool _loggingOut = false;
  bool _appearanceExpanded = false;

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

  Widget _item(IconData icon, String label, String route) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: () {
        Navigator.pop(context);
        Navigator.pushNamed(context, route);
      },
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
                : Colors.transparent,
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
      color: selected ? accent.withValues(alpha: 0.10) : Colors.transparent,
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
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  _item(Icons.visibility_outlined, 'Watchlist', '/watchlist'),
                  _item(Icons.pie_chart_outline, 'Portfolio', '/portfolio'),
                  _item(
                      Icons.notifications_none_rounded, 'Alerts', '/alerts'),
                  _item(Icons.workspace_premium_outlined, 'Subscription',
                      '/subscription'),
                  _item(Icons.person_outline, 'Profile', '/profile'),
                  _buildAppearanceSection(context),
                ],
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