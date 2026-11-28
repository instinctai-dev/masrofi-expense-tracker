import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/alerts.dart';
import '../state/scope.dart';
import '../widgets/common.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return Scaffold(
      appBar: simpleAppBar('الإشعارات', actions: const [SizedBox(width: 48)]),
      body: SafeArea(
        child: !app.alertsEnabled
            ? const EmptyState(
                icon: Icons.notifications_off_outlined,
                title: 'الإشعارات متوقفة',
                subtitle: 'فعّلها من المزيد > الإشعارات')
            : LiveQuery<List<AppAlert>>(
                app: app,
                query: () => buildAlerts(app.repo, app),
                builder: (context, list) {
                  if (list.isEmpty) {
                    return const EmptyState(
                        icon: Icons.check_circle_outline,
                        title: 'كل حاجة تمام',
                        subtitle: 'مفيش تنبيهات دلوقتي. مصاريفك ضمن الميزانية.');
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (c, i) {
                      final a = list[i];
                      return AppCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                  color: a.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12)),
                              child: Icon(a.icon, color: a.color, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(a.title,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                                  const SizedBox(height: 3),
                                  Text(a.body,
                                      style: TextStyle(color: ac.muted, fontSize: 12.5, height: 1.5)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
