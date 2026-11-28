import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'add_transaction_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'reports_screen.dart';
import 'transactions_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> {
  int index = 0;

  void goTo(int i) => setState(() => index = i);

  Future<void> _add() async {
    final type = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.ac.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: context.ac.border, borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 16),
              const Text('إضافة معاملة',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _AddOption(
                      icon: Icons.arrow_upward_rounded,
                      color: kRed,
                      label: 'إضافة مصروف',
                      onTap: () => Navigator.pop(c, 'expense'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _AddOption(
                      icon: Icons.arrow_downward_rounded,
                      color: kGreen,
                      label: 'إضافة دخل',
                      onTap: () => Navigator.pop(c, 'income'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (type != null && mounted) {
      await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AddTransactionScreen(type: type)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    final pages = <Widget>[
      HomeScreen(onSeeAll: () => goTo(1)),
      const TransactionsScreen(),
      const ReportsScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: index, children: pages),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: ac.card,
          border: Border(top: BorderSide(color: ac.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _NavItem(Icons.home_outlined, Icons.home_rounded, 'الرئيسية', index == 0, () => goTo(0)),
                _NavItem(Icons.receipt_long_outlined, Icons.receipt_long, 'المعاملات', index == 1, () => goTo(1)),
                Expanded(
                  child: Center(
                    child: GestureDetector(
                      onTap: _add,
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: kGreen,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: kGreen.withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4)),
                          ],
                        ),
                        child: const Icon(Icons.add, color: Colors.white, size: 28),
                      ),
                    ),
                  ),
                ),
                _NavItem(Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'التقارير', index == 2, () => goTo(2)),
                _NavItem(Icons.menu, Icons.menu, 'المزيد', index == 3, () => goTo(3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _AddOption({required this.icon, required this.color, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavItem(this.icon, this.activeIcon, this.label, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    final color = active ? kGreen : context.ac.muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? activeIcon : icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

