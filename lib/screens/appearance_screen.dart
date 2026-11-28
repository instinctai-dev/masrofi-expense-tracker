import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../widgets/common.dart';
import 'more_screen.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final dark = app.themeMode == ThemeMode.dark;
        return Scaffold(
          appBar: simpleAppBar('المظهر', actions: const [SizedBox(width: 48)]),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ThemeCard(
                        label: 'الوضع الفاتح',
                        dark: false,
                        selected: !dark,
                        onTap: () => app.setTheme(ThemeMode.light),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ThemeCard(
                        label: 'الوضع الداكن',
                        dark: true,
                        selected: dark,
                        onTap: () => app.setTheme(ThemeMode.dark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('اللغة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                AppCard(
                  onTap: () => showLanguageSheet(context),
                  child: Row(
                    children: [
                      Icon(Icons.language, color: ac.muted),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('العربية', style: TextStyle(fontWeight: FontWeight.w600))),
                      Icon(Icons.chevron_left, color: ac.muted),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text('العملة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                AppCard(
                  onTap: () => _pickCurrency(context),
                  child: Row(
                    children: [
                      Icon(Icons.toll_outlined, color: ac.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${app.currency.symbol} (${app.currency.code})',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Icon(Icons.chevron_left, color: ac.muted),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _pickCurrency(BuildContext context) {
    final app = context.app;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.ac.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            const Text('العملة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            for (final cur in kCurrencies)
              ListTile(
                title: Text('${cur.name} (${cur.code})'),
                leading: Text(cur.symbol, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                trailing: cur.code == app.currencyCode ? const Icon(Icons.check_circle, color: kGreen) : null,
                onTap: () {
                  app.setCurrency(cur.code);
                  Navigator.pop(c);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final String label;
  final bool dark;
  final bool selected;
  final VoidCallback onTap;
  const _ThemeCard({required this.label, required this.dark, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    final bg = dark ? const Color(0xFF1B2420) : const Color(0xFFF1F4F3);
    final bar = dark ? const Color(0xFF3A4742) : const Color(0xFFD5DCDA);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ac.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? kGreen : ac.border, width: selected ? 2 : 1),
        ),
        child: Column(
          children: [
            Container(
              height: 96,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 7, width: 50, decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 7),
                  Container(height: 7, width: 70, decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 7),
                  Container(height: 7, width: 38, decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(4))),
                  const Spacer(),
                  Container(height: 12, decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(5))),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? kGreen : Colors.transparent,
                border: Border.all(color: selected ? kGreen : ac.muted, width: 1.5),
              ),
              child: selected ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }
}
