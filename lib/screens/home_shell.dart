import 'package:flutter/material.dart';

import '../theme.dart';
import 'add_entry_screen.dart';
import 'analytics_screen.dart';
import 'expenses_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Bottom navigation: Home · Expenses · (+) · Analytics · Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static HomeShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<HomeShellState>();

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  int _index = 0;

  void goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          ExpensesScreen(),
          AnalyticsScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _BottomNav(index: _index, onTap: goTo),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _item(0, 'Home', Icons.home_outlined, Icons.home_rounded),
              _item(1, 'Expenses', Icons.receipt_long_outlined,
                  Icons.receipt_long),
              _addButton(context),
              _item(2, 'Analytics', Icons.bar_chart_outlined,
                  Icons.bar_chart_rounded),
              _item(3, 'Profile', Icons.person_outline, Icons.person),
            ],
          ),
        ),
      ),
    );
  }

  /// The "+" action. It takes an equal share of the row like the other
  /// items, so its centre lines up with their icons instead of floating
  /// above the bar.
  Widget _addButton(BuildContext context) {
    return Expanded(
      child: Center(
        child: Semantics(
          button: true,
          label: 'Add expense',
          excludeSemantics: true,
          child: Tooltip(
            message: 'Add expense',
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => openAddEntry(context),
                  child: const Center(
                    child: Icon(Icons.add, size: 24, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(int i, String label, IconData icon, IconData activeIcon) {
    final selected = i == index;
    final color = selected ? AppColors.primary : AppColors.muted;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: () => onTap(i),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? activeIcon : icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(label,
                  style: txt(10, weight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
