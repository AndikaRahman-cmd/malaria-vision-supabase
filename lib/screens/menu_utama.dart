import 'package:flutter/material.dart';

import '../widgets/navigasi_bawah.dart';
import 'deteksi.dart';
import 'riwayat.dart';
import 'beranda.dart';

/// Kerangka navigasi utama CytoMal dengan tepat 3 tab (DESIGN.md Section 8):
/// 0: Home | 1: Deteksi (+) | 2: History.
/// Akses Profil Peneliti berada di sudut kanan atas header Home.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _switchTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onSwitchTab: _switchTab),
          DetectionScreen(onGoToHistory: () => _switchTab(2)),
          HistoryScreen(onStartDetection: () => _switchTab(1)),
        ],
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _index,
        onTap: _switchTab,
      ),
    );
  }
}
