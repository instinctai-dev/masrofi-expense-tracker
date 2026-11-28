import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/format.dart';
import '../data/repository.dart';
import '../state/scope.dart';
import '../widgets/common.dart';
import 'appearance_screen.dart';
import 'budget_screen.dart';
import 'categories_screen.dart';
import 'export_screen.dart';
import 'goals_screen.dart';
import 'notifications_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _open(BuildContext c, Widget w) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  Future<void> _editName(BuildContext context) async {
    final app = context.app;
    final ctrl = TextEditingController(text: app.name);
    String? err;
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('الاسم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            maxLength: 30,
            decoration: InputDecoration(errorText: err, counterText: ''),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            TextButton(
              onPressed: () async {
                try {
                  await app.setName(ctrl.text);
                  if (c.mounted) Navigator.pop(c);
                } on ValidationError catch (e) {
                  setS(() => err = e.message);
                }
              },
              child: const Text('حفظ', style: TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          InkWell(
            onTap: () => _editName(context),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: kGreen,
                    child: Text(app.name.isEmpty ? '?' : app.name.characters.first,
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('حساب محلي على هذا الجهاز',
                            style: TextStyle(fontSize: 12.5, color: ac.muted)),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined, size: 20, color: ac.muted),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Row(Icons.flag_outlined, 'أهدافي المالية', onTap: () => _open(context, const GoalsScreen())),
                _Row(Icons.calendar_month_outlined, 'الميزانية الشهرية', onTap: () => _open(context, const BudgetScreen())),
                _Row(Icons.category_outlined, 'التصنيفات', onTap: () => _open(context, const CategoriesScreen())),
                _Row(Icons.notifications_none_rounded, 'الإشعارات',
                    onTap: () => _open(context, const NotificationsScreen()),
                    trailing: Switch(
                      value: app.alertsEnabled,
                      activeThumbColor: kGreen,
                      onChanged: (v) => app.setAlerts(v),
                    )),
                _Row(Icons.language, 'اللغة', value: 'العربية', onTap: () => showLanguageSheet(context)),
                _Row(Icons.wb_sunny_outlined, 'مظهر التطبيق',
                    value: app.themeMode == ThemeMode.dark ? 'داكن' : 'فاتح',
                    onTap: () => _open(context, const AppearanceScreen())),
                _Row(Icons.ios_share_rounded, 'تصدير ونسخ احتياطي', onTap: () => _open(context, const ExportScreen())),
                _Row(Icons.help_outline, 'المساعدة والدعم', onTap: () => _help(context)),
                _Row(Icons.shield_outlined, 'سياسة الخصوصية', onTap: () => _privacy(context), last: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Row(Icons.auto_awesome_outlined, 'تحميل بيانات تجريبية', onTap: () async {
                  final ok = await confirm(context, 'بيانات تجريبية', 'هيتم استبدال كل بياناتك الحالية ببيانات تجريبية. تكمل؟',
                      ok: 'استبدال', danger: true);
                  if (!ok) return;
                  await app.repo.clearAllData();
                  await app.repo.seedDemo();
                  await app.repo.setBudget(monthKey(today()), 400000);
                  app.changed();
                  if (context.mounted) toast(context, 'تم تحميل البيانات التجريبية');
                }),
                _Row(Icons.delete_sweep_outlined, 'مسح كل البيانات', color: kRed, last: true, onTap: () async {
                  final ok = await confirm(context, 'مسح كل البيانات',
                      'هتتحذف كل المعاملات والأهداف والميزانية نهائيًا. ينفع تعمل نسخة احتياطية الأول. تكمل؟',
                      ok: 'مسح', danger: true);
                  if (!ok) return;
                  await app.repo.clearAllData();
                  app.changed();
                  if (context.mounted) toast(context, 'تم مسح البيانات');
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: _Row(Icons.logout, 'تسجيل الخروج', color: kRed, last: true, hideChevron: true, onTap: () async {
              final ok = await confirm(context, 'تسجيل الخروج',
                  'هترجع لشاشة البداية. بياناتك هتفضل محفوظة على الجهاز.',
                  ok: 'خروج', danger: true);
              if (ok) await app.leaveSession();
            }),
          ),
          const SizedBox(height: 16),
          Center(child: Text('مصروفي 1.0.0', style: TextStyle(fontSize: 11.5, color: ac.muted))),
        ],
      ),
    );
  }

  void _help(BuildContext c) => showDialog<void>(
        context: c,
        builder: (d) => AlertDialog(
          title: const Text('المساعدة والدعم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: const Text(
              '• اضغط + لإضافة مصروف أو دخل.\n'
              '• اسحب أي معاملة في شاشة المعاملات لحذفها، ويمكنك التراجع.\n'
              '• من الميزانية الشهرية تقدر تحدد المبلغ ونسبة كل تصنيف.\n'
              '• من تصدير ونسخ احتياطي تقدر تحفظ تقرير PDF أو CSV أو نسخة كاملة JSON وتستعيدها.\n'
              '• كل شيء يعمل بدون إنترنت.'),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
        ),
      );

  void _privacy(BuildContext c) => showDialog<void>(
        context: c,
        builder: (d) => AlertDialog(
          title: const Text('سياسة الخصوصية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: const Text(
              'التطبيق يعمل بدون إنترنت. كل بياناتك محفوظة في قاعدة بيانات SQLite على جهازك فقط، '
              'ولا يتم إرسال أي شيء لأي خادم. أنت المتحكم الوحيد في النسخ الاحتياطية والتصدير.'),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
        ),
      );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;
  final Color? color;
  final bool last;
  final bool hideChevron;
  final Widget? trailing;
  const _Row(this.icon, this.label,
      {required this.onTap, this.value, this.color, this.last = false, this.hideChevron = false, this.trailing});

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    final c = color ?? context.textColor;
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 22, color: color ?? ac.muted),
                const SizedBox(width: 14),
                Expanded(child: Text(label, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c))),
                if (value != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(value!, style: TextStyle(fontSize: 12.5, color: ac.muted)),
                  ),
                if (trailing != null) trailing!,
                if (!hideChevron && trailing == null) Icon(Icons.chevron_left, color: ac.muted, size: 22),
              ],
            ),
          ),
        ),
        if (!last) Divider(height: 1, color: ac.border),
      ],
    );
  }
}

void showLanguageSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.ac.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          const Text('اللغة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const ListTile(title: Text('العربية'), trailing: Icon(Icons.check_circle, color: kGreen)),
          ListTile(
            enabled: false,
            title: const Text('English'),
            subtitle: const Text('قريبًا'),
            onTap: () {},
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
