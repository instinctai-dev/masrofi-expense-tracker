import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../state/scope.dart';
import '../widgets/common.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return Scaffold(
      appBar: simpleAppBar('التصنيفات', actions: const [SizedBox(width: 48)]),
      body: SafeArea(
        child: LiveQuery<List<CategoryTotal>>(
          app: app,
          query: () {
            final now = today();
            return app.repo.totalsByCategory(
                'expense',
                isoDate(DateTime(now.year, now.month, 1)),
                isoDate(DateTime(now.year, now.month + 1, 0)));
          },
          builder: (context, cats) {
            final total = cats.fold<int>(0, (a, c) => a + c.total);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                for (final c in cats)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      onTap: () => showCategorySheet(context, existing: c.category),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          CategoryAvatar(icon: c.category.icon, color: c.category.color, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(c.category.name,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(app.money(c.total),
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(total == 0 ? '0%' : fmtPercent(c.total / total * 100),
                                  style: TextStyle(fontSize: 12, color: ac.muted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => showCategorySheet(context),
                  icon: const Icon(Icons.add, color: kGreen),
                  label: const Text('إضافة تصنيف جديد',
                      style: TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    side: const BorderSide(color: kGreen),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Add or edit an expense category.
Future<void> showCategorySheet(BuildContext context, {Category? existing}) async {
  final app = context.app;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  var icon = existing?.icon ?? 'more';
  var color = existing?.color ?? kCategoryColors.first;
  String? error;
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
              Text(existing == null ? 'تصنيف جديد' : 'تعديل التصنيف',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              const FieldLabel('الاسم'),
              TextField(
                controller: nameCtrl,
                maxLength: 30,
                decoration: InputDecoration(hintText: 'مثال: صحة', counterText: '', errorText: error),
              ),
              const SizedBox(height: 10),
              const FieldLabel('الأيقونة'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in kIcons.entries)
                    GestureDetector(
                      onTap: () => setS(() => icon = e.key),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: icon == e.key ? Color(color).withValues(alpha: 0.18) : null,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: icon == e.key ? Color(color) : c.ac.border,
                              width: icon == e.key ? 2 : 1),
                        ),
                        child: Icon(e.value, size: 22, color: icon == e.key ? Color(color) : c.ac.muted),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const FieldLabel('اللون'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final col in kCategoryColors)
                    GestureDetector(
                      onTap: () => setS(() => color = col),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: Color(col), shape: BoxShape.circle),
                        child: color == col
                            ? const Icon(Icons.check, color: Colors.white, size: 18)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              PrimaryButton('حفظ', onPressed: () async {
                try {
                  if (existing == null) {
                    await app.repo.addCategory(
                        name: nameCtrl.text, type: 'expense', icon: icon, color: color);
                  } else {
                    await app.repo.updateCategory(existing.id,
                        name: nameCtrl.text, icon: icon, color: color);
                  }
                  app.changed();
                  if (c.mounted) Navigator.pop(c);
                } on ValidationError catch (e) {
                  setS(() => error = e.message);
                }
              }),
              if (existing != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    final nav = Navigator.of(c);
                    final ok = await confirm(c, 'حذف التصنيف',
                        'هتتنقل معاملات "${existing.name}" لتصنيف "أخرى". تكمل؟',
                        ok: 'حذف', danger: true);
                    if (!ok) return;
                    try {
                      await app.repo.deleteCategory(existing.id);
                      app.changed();
                      nav.pop();
                    } on ValidationError catch (e) {
                      setS(() => error = e.message);
                    }
                  },
                  icon: const Icon(Icons.delete_outline, color: kRed),
                  label: const Text('حذف التصنيف', style: TextStyle(color: kRed)),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  nameCtrl.dispose();
}
