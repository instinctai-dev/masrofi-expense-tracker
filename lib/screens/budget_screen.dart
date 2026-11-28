import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../state/scope.dart';
import '../widgets/common.dart';

class _BudgetData {
  final int budget;
  final int spent;
  final List<CategoryTotal> cats;
  _BudgetData(this.budget, this.spent, this.cats);
}

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return Scaffold(
      appBar: simpleAppBar('الميزانية الشهرية', actions: const [SizedBox(width: 48)]),
      body: SafeArea(
        child: LiveQuery<_BudgetData>(
          app: app,
          query: () async {
            final now = today();
            final f = isoDate(DateTime(now.year, now.month, 1));
            final t = isoDate(DateTime(now.year, now.month + 1, 0));
            return _BudgetData(
              await app.repo.budgetFor(monthKey(now)),
              await app.repo.total('expense', f, t),
              await app.repo.totalsByCategory('expense', f, t),
            );
          },
          builder: (context, d) {
            final progress = d.budget == 0 ? 0.0 : (d.spent / d.budget).clamp(0.0, 1.0);
            final over = d.budget > 0 && d.spent > d.budget;
            final cats = d.cats.where((c) => c.category.budgetPercent > 0 || c.total > 0).toList();
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                    children: [
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('الميزانية الحالية',
                                          style: TextStyle(fontSize: 12.5, color: ac.muted)),
                                      const SizedBox(height: 4),
                                      Text(app.money(d.budget),
                                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(color: ac.softGreen, shape: BoxShape.circle),
                                  child: const Icon(Icons.track_changes, color: kGreen),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 9,
                                backgroundColor: ac.border,
                                color: over ? kRed : kGreen,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text('المصروف ${app.money(d.spent)}',
                                      style: TextStyle(fontSize: 12, color: ac.muted)),
                                ),
                                Text(
                                    over
                                        ? 'تجاوز بـ ${app.money(d.spent - d.budget)}'
                                        : 'المتبقي ${app.money(d.budget - d.spent)}',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: over ? kRed : kGreen)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text('توزيع الميزانية',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      for (final c in cats)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _AllocRow(
                            c: c,
                            budget: d.budget,
                            moneyOf: app.money,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: PrimaryButton('تعديل الميزانية',
                      icon: Icons.edit_outlined,
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => EditBudgetScreen(currentBudget: d.budget)))),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AllocRow extends StatelessWidget {
  final CategoryTotal c;
  final int budget;
  final String Function(int) moneyOf;
  const _AllocRow({required this.c, required this.budget, required this.moneyOf});

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    final alloc = (budget * c.category.budgetPercent / 100).round();
    final ratio = alloc == 0 ? (c.total > 0 ? 1.0 : 0.0) : (c.total / alloc).clamp(0.0, 1.0);
    final over = budget > 0 && c.total > alloc;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        children: [
          Row(
            children: [
              CategoryAvatar(icon: c.category.icon, color: c.category.color, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Text(c.category.name,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(moneyOf(alloc),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                  Text(fmtPercent(c.category.budgetPercent),
                      style: TextStyle(fontSize: 11.5, color: ac.muted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: ac.border,
              color: over ? kRed : Color(c.category.color),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text('المصروف ${moneyOf(c.total)}',
                    style: TextStyle(fontSize: 11, color: over ? kRed : ac.muted)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class EditBudgetScreen extends StatefulWidget {
  final int currentBudget;
  const EditBudgetScreen({super.key, required this.currentBudget});
  @override
  State<EditBudgetScreen> createState() => _EditBudgetScreenState();
}

class _EditBudgetScreenState extends State<EditBudgetScreen> {
  final _total = TextEditingController();
  final Map<int, TextEditingController> _pcts = {};
  List<Category> _cats = [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _total.text = widget.currentBudget == 0 ? '' : (widget.currentBudget / 100).toStringAsFixed(widget.currentBudget % 100 == 0 ? 0 : 2);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cats = await context.app.repo.categories('expense');
      if (!mounted) return;
      setState(() {
        _cats = cats;
        for (final c in cats) {
          _pcts[c.id] = TextEditingController(text: _fmtPct(c.budgetPercent));
        }
      });
    });
  }

  String _fmtPct(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  @override
  void dispose() {
    _total.dispose();
    for (final c in _pcts.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _sum() {
    var s = 0.0;
    for (final c in _pcts.values) {
      s += double.tryParse(c.text.trim().replaceAll('٫', '.').replaceAll(',', '.')) ?? 0;
    }
    return s;
  }

  void _equalSplit() {
    if (_cats.isEmpty) return;
    final each = (100 / _cats.length * 10).floor() / 10;
    var left = 100.0;
    for (var i = 0; i < _cats.length; i++) {
      final v = i == _cats.length - 1 ? double.parse(left.toStringAsFixed(1)) : each;
      left -= v;
      _pcts[_cats[i].id]!.text = _fmtPct(v);
    }
    setState(() {});
  }

  Future<void> _save() async {
    final total = parseAmount(_total.text, allowZero: true);
    if (total == null) {
      setState(() => _error = 'اكتب مبلغ الميزانية');
      return;
    }
    final map = <int, double>{};
    for (final e in _pcts.entries) {
      final v = double.tryParse(e.value.text.trim().replaceAll('٫', '.').replaceAll(',', '.'));
      if (v == null && e.value.text.trim().isNotEmpty) {
        setState(() => _error = 'نسبة غير صحيحة');
        return;
      }
      map[e.key] = v ?? 0;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = context.app;
    final nav = Navigator.of(context);
    try {
      await app.repo.setBudgetPercents(map);
      await app.repo.setBudget(monthKey(today()), total);
      app.changed();
      nav.pop();
    } on ValidationError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    final sum = _sum();
    final ok = (sum - 100).abs() < 0.01;
    return Scaffold(
      appBar: simpleAppBar('تعديل الميزانية', actions: const [SizedBox(width: 48)]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            const FieldLabel('إجمالي الميزانية الشهرية'),
            TextField(
              controller: _total,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]'))],
              decoration: InputDecoration(hintText: '0', suffixText: app.symbol),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(
                    child: Text('توزيع النسب', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
                TextButton(onPressed: _equalSplit, child: const Text('توزيع متساوٍ', style: TextStyle(color: kGreen))),
              ],
            ),
            for (final c in _cats)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      CategoryAvatar(icon: c.icon, color: c.color, size: 36),
                      const SizedBox(width: 10),
                      Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                      SizedBox(
                        width: 84,
                        child: TextField(
                          controller: _pcts[c.id],
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]'))],
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                              suffixText: '%',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (ok ? kGreen : kRed).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(ok ? Icons.check_circle : Icons.error_outline, color: ok ? kGreen : kRed, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        ok ? 'المجموع 100%' : 'المجموع ${sum.toStringAsFixed(sum == sum.roundToDouble() ? 0 : 1)}% (لازم يكون 100%)',
                        style: TextStyle(color: ok ? kGreen : kRed, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 13)),
              ),
            const SizedBox(height: 16),
            Text('تنطبق الميزانية الجديدة على الشهر الحالي وما بعده.',
                style: TextStyle(fontSize: 12, color: ac.muted)),
            const SizedBox(height: 14),
            PrimaryButton(_busy ? '...' : 'حفظ', onPressed: _busy ? null : _save),
          ],
        ),
      ),
    );
  }
}
