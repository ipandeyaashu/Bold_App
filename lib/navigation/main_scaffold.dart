import 'package:flutter/material.dart';
import '../features/s04_dashboard/presentation/screens/home_dashboard_screen.dart';

/// MainScaffold — placeholder used by /dashboard route in future releases.
/// Currently the MVP flow ends at PersonalizationScreen and navigates to
/// /dashboard; this keeps the named-route alive so the app does not throw.
/// Replace this stub with the full bottom-navigation shell when S04+ are ready.
class MainScaffold extends StatelessWidget {
  const MainScaffold({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeDashboardScreen();
  }
}
