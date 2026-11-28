import 'package:flutter/material.dart';

/// Side menu opened by the hamburger icon in [CurvedHeader].
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String label, String route) {
      return ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: () {
          Navigator.pop(context);
          Navigator.pushNamed(context, route);
        },
      );
    }

    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            item(Icons.visibility_outlined, 'Watchlist', '/watchlist'),
            item(Icons.pie_chart_outline, 'Portfolio', '/portfolio'),
            item(Icons.notifications_none_rounded, 'Alerts', '/alerts'),
            item(Icons.workspace_premium_outlined, 'Subscription',
                '/subscription'),
            item(Icons.person_outline, 'Profile', '/profile'),
          ],
        ),
      ),
    );
  }
}