import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../services/alerts.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'add_transaction_screen.dart';
import 'categories_screen.dart';
import 'notifications_screen.dart';

class _HomeData {
  final int spent;
  final int budget;
  final List<CategoryTotal> cats;
  final List<Txn> recent;
  final int alerts;
  _HomeData(this.spent, this.budget, this.cats, this.recent, this.alerts);
}

class HomeScreen extends StatelessWidget {
  final VoidCallback onSeeAll;
  const HomeScreen({super.key, required this.onSeeAll});

  Future<_HomeData> _load(AppState app) async {
    final repo = app.repo;
    final now = today();
    final from = isoDate(DateTime(now.year, now.month, 1));
    final to = isoDate(DateTime(now.year, now.month + 1, 0));
    final spent = await repo.total('expense', from, to);
    final budget = await repo.budgetFor(monthKey(now));
    final cats = await repo.totalsByCategory('expense', from, to);
    final recent = await repo.txns(limit: 5);
    final alerts = app.alertsEnabled ? (await buildAlerts(repo, app)).length : 0;
    return _HomeData(spent, budget, cats, recent, alerts);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return LiveQuery<_HomeData>(
      app: app,
      query: () => _load(app),
      builder: (context, d) {
        final remaining = d.budget - d.spent;
        final visible = d.cats.where((c) => c.total > 0).toList()
          ..sort((a, b) => b.total.compareTo(a.total));
        final total = visible.fold<int>(0, (a, c) => a + c.total);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: ac.softGreen,
                  child: Text(
                    app.name.isEmpty ? '?' : app.name.characters.first,
                    style: const TextStyle(
                        color: kGreen, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مرحباً، ${app.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      Text('إليك ملخص مصاريفك هذا الشهر',
                          style: TextStyle(fontSize: 11.5, color: ac.muted)),
                    ],
                  ),
                ),
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_none_rounded, size: 26),
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                    ),
                    if (d.alerts > 0)
                      Positioned(
                        top: 10,
                        left: 12,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: kRed,
                            shape: BoxShape.circle,
                            border: Border.all(color: ac.bg, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF12A876), Color(0xFF0B8F65)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('إجمالي المصاريف',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(app.money(d.spent),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                    child: const Icon(Icons.account_balance_wallet_outlined,
                        color: Colors.white, size: 24),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'الميزانية الشهرية',
                    value: app.money(d.budget),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniStat(
                    label: 'المتبقي من الميزانية',
                    value: app.money(remaining),
                    negative: remaining < 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionTitle('تصنيف المصاريف',
                action: 'عرض الكل',
                onAction: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const CategoriesScreen()))),
            const SizedBox(height: 12),
            AppCard(
              child: total == 0
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: EmptyState(
                        icon: Icons.pie_chart_outline,
                        title: 'لا توجد مصاريف هذا الشهر',
                        subtitle: 'اضغط + لإضافة أول مصروف',
                      ),
                    )
                  : Row(
                      children: [
                        DonutChart(
                          size: 128,
                          thickness: 20,
                          slices: [for (final c in visible) DonutSlice(c.total.toDouble(), Color(c.category.color))],
                          center: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(fmtNum(total),
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                              Text(app.symbol, style: TextStyle(fontSize: 11, color: ac.muted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            children: [
                              for (final c in visible.take(5))
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    children: [
                                      Container(
                                          width: 9,
                                          height: 9,
                                          decoration: BoxDecoration(
                                              color: Color(c.category.color), shape: BoxShape.circle)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                          child: Text(c.category.name,
                                              style: const TextStyle(fontSize: 12.5))),
                                      Text(fmtPercent(c.total / total * 100),
                                          style: TextStyle(fontSize: 12.5, color: ac.muted)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 22),
            SectionTitle('آخر المعاملات', action: 'عرض الكل', onAction: onSeeAll),
            const SizedBox(height: 10),
            if (d.recent.isEmpty)
              const AppCard(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: EmptyState(icon: Icons.receipt_long_outlined, title: 'لا توجد معاملات بعد'),
                ),
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < d.recent.length; i++) ...[
                      TxnTile(
                        txn: d.recent[i],
                        app: app,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => AddTransactionScreen(
                                    type: d.recent[i].type, edit: d.recent[i]))),
                      ),
                      if (i != d.recent.length - 1) Divider(height: 1, color: ac.border),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final bool negative;
  const _MiniStat({required this.label, required this.value, this.negative = false});
  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: ac.softGreen, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: kGreen, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: negative ? kRed : context.textColor)),
        ],
      ),
    );
  }
}

class TxnTile extends StatelessWidget {
  final Txn txn;
  final AppState app;
  final VoidCallback? onTap;
  final bool showDate;
  const TxnTile({super.key, required this.txn, required this.app, this.onTap, this.showDate = true});

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    final title = txn.note.isNotEmpty ? txn.note : txn.catName;
    final sub = '${relativeDate(parseIso(txn.date))} · ${txn.catName}';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            CategoryAvatar(icon: txn.catIcon, color: txn.catColor, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(fontSize: 11.5, color: ac.muted)),
                ],
              ),
            ),
            Text(
              '${txn.isExpense ? '-' : '+'} ${app.money(txn.amount)}',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: txn.isExpense ? kRed : kGreen),
            ),
          ],
        ),
      ),
    );
  }
}
