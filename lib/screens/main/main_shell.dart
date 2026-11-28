import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../history_screen.dart';
import '../lab_workspace_screen.dart';
import '../patients_screen.dart';
import '../profile_screen.dart';
import 'home_screen.dart';

/// Kerangka utama dengan bottom navigation:
/// Beranda, Scan, Riwayat, Pasien (CRUD), Profil.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(
        onOpenScan: () => _goTo(1),
        onOpenHistory: () => _goTo(2),
        onOpenPatients: () => _goTo(3),
      ),
      const LabWorkspaceScreen(),
      const HistoryScreen(),
      const PatientsScreen(),
      const ProfileScreen(),
    ];

    Widget dest(IconData icon, IconData selected, String label) =>
        NavigationDestination(
          icon: Icon(icon),
          selectedIcon: Icon(selected, color: AppTheme.primaryTeal),
          label: label,
        );

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: AppTheme.primaryTealLight,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected)
                  ? AppTheme.primaryTealDark
                  : AppTheme.textMuted,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _goTo,
          height: 64,
          destinations: [
            dest(
              Icons.space_dashboard_outlined,
              Icons.space_dashboard,
              'Beranda',
            ),
            dest(Icons.biotech_outlined, Icons.biotech, 'Scan'),
            dest(Icons.history_outlined, Icons.history, 'Riwayat'),
            dest(Icons.people_outline, Icons.people, 'Pasien'),
            dest(Icons.person_outline, Icons.person, 'Profil'),
          ],
        ),
      ),
    );
  }
}
