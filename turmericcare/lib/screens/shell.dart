import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme.dart';
import '../widgets/scan_flow.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';

/// Main frame: 4 tabs + a big centre scan button.
class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _i = 0;
  void _go(int i) => setState(() => _i = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onTab: _go),
      const HistoryScreen(),
      const LibraryScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _i, children: pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _ScanFab(onTap: () => startScan(context)),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        elevation: 12,
        shadowColor: Colors.black26,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          _NavItem(icon: Icons.home_outlined, active: Icons.home_rounded, label: 'Home', selected: _i == 0, onTap: () => _go(0)),
          _NavItem(icon: Icons.history_outlined, active: Icons.history_rounded, label: 'History', selected: _i == 1, onTap: () => _go(1)),
          const SizedBox(width: 72),
          _NavItem(icon: Icons.local_library_outlined, active: Icons.local_library_rounded, label: 'Library', selected: _i == 2, onTap: () => _go(2)),
          _NavItem(icon: Icons.person_outline_rounded, active: Icons.person_rounded, label: 'Profile', selected: _i == 3, onTap: () => _go(3)),
        ]),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon, active;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.active, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => Expanded(
        child: InkResponse(
          onTap: onTap,
          radius: 36,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(horizontal: selected ? 16 : 0, vertical: 4),
              decoration: BoxDecoration(color: selected ? kLeaf.withValues(alpha: 0.12) : Colors.transparent, borderRadius: BorderRadius.circular(20)),
              child: Icon(selected ? active : icon, color: selected ? kLeaf : kMuted, size: 24),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? kLeaf : kMuted),
              child: Text(label),
            ),
          ]),
        ),
      );
}

class _ScanFab extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanFab({required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: RepaintBoundary(child: Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: kGoldGradient,
            boxShadow: [BoxShadow(color: kTurmeric.withValues(alpha: 0.5), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: const Icon(Icons.center_focus_strong_rounded, color: Colors.white, size: 32),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scaleXY(begin: 1, end: 1.05, duration: 1800.ms, curve: Curves.easeInOut)),
      );
}
