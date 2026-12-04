import 'package:flutter/material.dart';

import '../home/home_screen.dart';
import '../learn/learn_screen.dart';
import '../practice/practice_screen.dart';
import '../scan/scan_screen.dart';

/// Holds the bottom navigation bar and switches between the four tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  // Only the open tab is built, so only one tab uses the camera at a time.
  Widget _page() {
    switch (_index) {
      case 0:
        return HomeScreen(
          onOpenScan: () => _go(1),
          onOpenLearn: () => _go(2),
          onOpenPractice: () => _go(3),
        );
      case 1:
        return const ScanScreen();
      case 2:
        return const LearnScreen();
      default:
        return const PracticeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _page()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_camera_outlined),
            selectedIcon: Icon(Icons.photo_camera),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: Icon(Icons.spellcheck),
            selectedIcon: Icon(Icons.spellcheck),
            label: 'Practice',
          ),
        ],
      ),
    );
  }
}
