import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/repository.dart';
import '../state/app_state.dart';

class AppAlert {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  const AppAlert(this.icon, this.color, this.title, this.body);
}

Future<List<AppAlert>> buildAlerts(Repository repo, AppState app) async {
  final now = today();
  final from = isoDate(DateTime(now.year, now.month, 1));
  final to = isoDate(DateTime(now.year, now.month + 1, 0));
  final budget = await repo.budgetFor(monthKey(now));
  final spent = await repo.total('expense', from, to);
  final out = <AppAlert>[];
  if (budget <= 0) {
    out.add(const AppAlert(Icons.flag_outlined, Color(0xFF3B82F6),
        'حدد ميزانية الشهر', 'ضبط الميزانية يساعدك تتابع مصاريفك وتاخد تنبيهات.'));
  } else {
    final pct = spent / budget * 100;
    if (spent > budget) {
      out.add(AppAlert(Icons.warning_amber_rounded, const Color(0xFFE5484D),
          'تجاوزت ميزانية الشهر',
          'صرفت ${app.money(spent)} من ${app.money(budget)}، زيادة ${app.money(spent - budget)}.'));
    } else if (pct >= 80) {
      out.add(AppAlert(Icons.notifications_active_outlined, const Color(0xFFF59E0B),
          'قربت تخلص ميزانية الشهر',
          'وصلت إلى ${pct.round()}% من الميزانية، المتبقي ${app.money(budget - spent)}.'));
    }
    final cats = await repo.totalsByCategory('expense', from, to);
    for (final c in cats) {
      final alloc = budget * c.category.budgetPercent / 100;
      if (c.category.budgetPercent > 0 && c.total > alloc) {
        out.add(AppAlert(Icons.pie_chart_outline, Color(c.category.color),
            'تجاوزت ميزانية ${c.category.name}',
            'صرفت ${app.money(c.total)} من المخصص ${app.money(alloc.round())}.'));
      }
    }
  }
  for (final g in await repo.goals()) {
    if (g.reached) {
      out.add(AppAlert(Icons.emoji_events_outlined, const Color(0xFF0E9F6E),
          'حققت هدف "${g.name}"', 'وصلت إلى ${app.money(g.target)}. مبروك!'));
    }
  }
  return out;
}
