import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../state/scope.dart';
import '../widgets/common.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return Scaffold(
      appBar: simpleAppBar('أهدافي المالية', actions: const [SizedBox(width: 48)]),
      body: SafeArea(
        child: LiveQuery<List<Goal>>(
          app: app,
          query: app.repo.goals,
          builder: (context, goals) {
            return Column(
              children: [
                Expanded(
                  child: goals.isEmpty
                      ? const EmptyState(
                          icon: Icons.flag_outlined,
                          title: 'لا توجد أهداف بعد',
                          subtitle: 'أضف هدف زي "سفر" أو "صندوق طوارئ" وتابع تقدمك')
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          itemCount: goals.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (c, i) {
                            final g = goals[i];
                            return AppCard(
                              onTap: () => _goalActions(context, g),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                            color: ac.softGreen, borderRadius: BorderRadius.circular(12)),
                                        child: Icon(g.reached ? Icons.emoji_events_outlined : Icons.flag_outlined,
                                            color: kGreen),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(g.name,
                                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                            if (g.deadline != null)
                                              Text('الموعد: ${fmtDate(parseIso(g.deadline!))}',
                                                  style: TextStyle(fontSize: 11.5, color: ac.muted)),
                                          ],
                                        ),
                                      ),
                                      Text('${(g.progress * 100).round()}%',
                                          style: const TextStyle(color: kGreen, fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                        value: g.progress, minHeight: 8, backgroundColor: ac.border, color: kGreen),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(app.money(g.saved), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                                      Text(' من ${app.money(g.target)}',
                                          style: TextStyle(color: ac.muted, fontSize: 12.5)),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: PrimaryButton('إضافة هدف جديد',
                      icon: Icons.add, onPressed: () => _addGoal(context)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _goalActions(BuildContext context, Goal g) async {
    final app = context.app;
    final r = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.ac.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            Text(g.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ListTile(
                leading: const Icon(Icons.add_circle_outline, color: kGreen),
                title: const Text('إضافة مبلغ للهدف'),
                onTap: () => Navigator.pop(c, 'add')),
            ListTile(
                leading: const Icon(Icons.delete_outline, color: kRed),
                title: const Text('حذف الهدف', style: TextStyle(color: kRed)),
                onTap: () => Navigator.pop(c, 'del')),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (r == 'add') {
      final amount = await _askAmount(context, 'إضافة مبلغ إلى "${g.name}"');
      if (amount != null) {
        await app.repo.addToGoal(g.id, amount);
        app.changed();
      }
    } else if (r == 'del') {
      final ok = await confirm(context, 'حذف الهدف', 'هتحذف الهدف "${g.name}". تكمل؟',
          ok: 'حذف', danger: true);
      if (ok) {
        await app.repo.deleteGoal(g.id);
        app.changed();
      }
    }
  }

  Future<int?> _askAmount(BuildContext context, String title) async {
    final ctrl = TextEditingController();
    String? err;
    final r = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]'))],
            decoration: InputDecoration(hintText: '0.00', errorText: err),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            TextButton(
              onPressed: () {
                final v = parseAmount(ctrl.text);
                if (v == null) {
                  setS(() => err = 'اكتب مبلغ صحيح');
                } else {
                  Navigator.pop(c, v);
                }
              },
              child: const Text('حفظ', style: TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    return r;
  }

  Future<void> _addGoal(BuildContext context) async {
    final app = context.app;
    final name = TextEditingController();
    final target = TextEditingController();
    DateTime? deadline;
    String? err;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.ac.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(c).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('هدف جديد', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                const FieldLabel('اسم الهدف'),
                TextField(controller: name, maxLength: 40, decoration: const InputDecoration(hintText: 'مثال: سفر', counterText: '')),
                const SizedBox(height: 8),
                const FieldLabel('المبلغ المستهدف'),
                TextField(
                  controller: target,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]'))],
                  decoration: InputDecoration(hintText: '0', suffixText: app.symbol),
                ),
                const SizedBox(height: 8),
                const FieldLabel('الموعد (اختياري)'),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: c,
                      initialDate: DateTime.now().add(const Duration(days: 90)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(DateTime.now().year + 30),
                      locale: const Locale('ar'),
                    );
                    if (d != null) setS(() => deadline = d);
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(deadline == null ? 'اختر تاريخ' : fmtDate(deadline!)),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(err!, style: const TextStyle(color: kRed, fontSize: 13)),
                  ),
                const SizedBox(height: 16),
                PrimaryButton('حفظ', onPressed: () async {
                  final t = parseAmount(target.text);
                  if (t == null) {
                    setS(() => err = 'اكتب مبلغ هدف صحيح');
                    return;
                  }
                  try {
                    await app.repo.addGoal(name.text, t,
                        deadline: deadline == null ? null : isoDate(deadline!));
                    app.changed();
                    if (c.mounted) Navigator.pop(c);
                  } on ValidationError catch (e) {
                    setS(() => err = e.message);
                  }
                }),
              ],
            ),
          ),
        ),
      ),
    );
    name.dispose();
    target.dispose();
  }
}
