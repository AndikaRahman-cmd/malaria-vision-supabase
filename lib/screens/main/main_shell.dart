import 'package:flutter/material.dart';

import '../../shared/components/app_bottom_nav.dart';
import '../articles_screen.dart';
import '../detection_screen.dart';
import '../history_screen.dart';
import '../profile_screen.dart';
import 'home_screen.dart';

/// Kerangka navigasi utama dengan 5 tab seragam untuk kedua peran (DESIGN.md Section 8).
/// Urutan wajib: Home → Artikel → Deteksi (+) → History → Akun.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  String _articleSearchQuery = '';

  void _switchTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
  }

  void _openArticleSearch(String query) {
    setState(() {
      _articleSearchQuery = query;
      _index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onSwitchTab: _switchTab,
            onSearchArticles: _openArticleSearch,
          ),
          ArticlesScreen(initialQuery: _articleSearchQuery),
          const DetectionScreen(),
          HistoryScreen(onStartDetection: () => _switchTab(2)),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _index,
        onTap: _switchTab,
      ),
    );
  }
}
