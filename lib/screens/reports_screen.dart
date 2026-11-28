import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'export_screen.dart';

enum Period { week, month, year }

class PeriodRange {
  final DateTime from;
  final DateTime to;
  final String label;
  PeriodRange(this.from, this.to, this.label);
}

PeriodRange rangeFor(Period p, DateTime anchor) {
  switch (p) {
    case Period.week:
      final s = weekStart(anchor);
      final e = DateTime(s.year, s.month, s.day + 6);
      final label = s.month == e.month
          ? '${s.day} - ${e.day} ${arMonths[e.month - 1]}'
          : '${s.day} ${arMonths[s.month - 1]} - ${e.day} ${arMonths[e.month - 1]}';
      return PeriodRange(s, e, label);
    case Period.month:
      final s = DateTime(anchor.year, anchor.month, 1);
      final e = DateTime(anchor.year, anchor.month + 1, 0);
      return PeriodRange(s, e, '${arMonths[anchor.month - 1]} ${anchor.year}');
    case Period.year:
      return PeriodRange(DateTime(anchor.year, 1, 1), DateTime(anchor.year, 12, 31), '${anchor.year}');
  }
}

DateTime shiftAnchor(Period p, DateTime a, int dir) {
  switch (p) {
    case Period.week:
      return DateTime(a.year, a.month, a.day + 7 * dir);
    case Period.month:
      return DateTime(a.year, a.month + dir, 1);
    case Period.year:
      return DateTime(a.year + dir, 1, 1);
  }
}

class _ReportData {
  final List<CategoryTotal> cats;
  final Map<String, int> byDate;
  final int income;
  final int expense;
  _ReportData(this.cats, this.byDate, this.income, this.expense);
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Period _period = Period.month;
  DateTime _anchor = today();

  bool get _canGoNext {
    final cur = rangeFor(_period, today());
    final r = rangeFor(_period, _anchor);
    return r.to.isBefore(cur.from);
  }

  Future<_ReportData> _load(AppState app) async {
    final r = rangeFor(_period, _anchor);
    final f = isoDate(r.from);
    final t = isoDate(r.to);
    final cats = await app.repo.totalsByCategory('expense', f, t);
    final byDate = await app.repo.totalsByDate('expense', f, t);
    final income = await app.repo.total('income', f, t);
    final expense = await app.repo.total('expense', f, t);
    return _ReportData(cats, byDate, income, expense);
  }

  List<BarDatum> _bars(_ReportData d) {
    final r = rangeFor(_period, _anchor);
    switch (_period) {
      case Period.week:
        const short = {6: 'سبت', 7: 'أحد', 1: 'اثنين', 2: 'ثلاثاء', 3: 'أربعاء', 4: 'خميس', 5: 'جمعة'};
        return [
          for (var i = 0; i < 7; i++)
            () {
              final day = DateTime(r.from.year, r.from.month, r.from.day + i);
              return BarDatum(short[day.weekday]!, (d.byDate[isoDate(day)] ?? 0) / 100);
            }()
        ];
      case Period.month:
        final n = r.to.day;
        return [
          for (var i = 1; i <= n; i++)
            BarDatum('$i', (d.byDate[isoDate(DateTime(r.from.year, r.from.month, i))] ?? 0) / 100,
                showLabel: i == 1 || i % 5 == 0),
        ];
      case Period.year:
        final sums = List<int>.filled(12, 0);
        d.byDate.forEach((k, v) => sums[int.parse(k.substring(5, 7)) - 1] += v);
        return [for (var i = 0; i < 12; i++) BarDatum(arMonthsShort[i], sums[i] / 100)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    final r = rangeFor(_period, _anchor);
    final barTitle = switch (_period) {
      Period.week => 'المصروفات خلال الأسبوع',
      Period.month => 'المصروفات خلال الشهر',
      Period.year => 'المصروفات خلال السنة',
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
          child: Row(
            children: [
              const SizedBox(width: 40),
              const Expanded(
                child: Text('التقارير',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: 'تصدير',
                icon: const Icon(Icons.ios_share_rounded, size: 22),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ExportScreen())),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: ac.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ac.border),
            ),
            child: Row(
              children: [
                for (final e in {Period.week: 'الأسبوع', Period.month: 'الشهر', Period.year: 'السنة'}.entries)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _period = e.key;
                        _anchor = today();
                      }),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _period == e.key ? ac.softGreen : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(e.value,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _period == e.key ? kGreen : ac.muted)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() => _anchor = shiftAnchor(_period, _anchor, -1)),
              ),
              SizedBox(
                width: 170,
                child: Text(r.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _canGoNext
                    ? () => setState(() => _anchor = shiftAnchor(_period, _anchor, 1))
                    : null,
              ),
            ],
          ),
        ),
        Expanded(
          child: LiveQuery<_ReportData>(
            key: ValueKey('${_period.name}|${r.from}'),
            app: app,
            query: () => _load(app),
            builder: (context, d) {
              final visible = d.cats.where((c) => c.total > 0).toList()
                ..sort((a, b) => b.total.compareTo(a.total));
              final total = d.expense;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  AppCard(
                    child: total == 0
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: EmptyState(
                                icon: Icons.pie_chart_outline,
                                title: 'لا توجد مصاريف في هذه الفترة'),
                          )
                        : Row(
                            children: [
                              DonutChart(
                                size: 132,
                                thickness: 22,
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
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  children: [
                                    for (final c in visible)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 3.5),
                                        child: Row(
                                          children: [
                                            Container(
                                                width: 9,
                                                height: 9,
                                                decoration: BoxDecoration(
                                                    color: Color(c.category.color),
                                                    shape: BoxShape.circle)),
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _Stat('الدخل', app.money(d.income), kGreen)),
                      const SizedBox(width: 10),
                      Expanded(child: _Stat('المصروف', app.money(d.expense), kRed)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _Stat('الصافي', app.money(d.income - d.expense),
                              d.income - d.expense < 0 ? kRed : context.textColor)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(barTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: BarChart(data: _bars(d), height: 170),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: ac.muted)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
          ),
        ],
      ),
    );
  }
}
