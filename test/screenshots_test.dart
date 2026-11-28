@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofi/app.dart';
import 'package:masrofi/data/db.dart';
import 'package:masrofi/data/repository.dart';
import 'package:masrofi/state/app_state.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_fonts.dart';

final _key = GlobalKey();

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  await settle(t);
  final boundary = t.renderObject(find.byKey(_key)) as RenderRepaintBoundary;
  final bytes = await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  Directory('screenshots').createSync(recursive: true);
  File('screenshots/$name.png').writeAsBytesSync(bytes!);
}

Future<void> tapText(WidgetTester t, String text, {int index = 0}) async {
  await t.tap(find.text(text).at(index));
  await settle(t);
}

void pop(WidgetTester t) {
  t.state<NavigatorState>(find.byType(Navigator).last).pop();
}

void main() {
  testWidgets('capture all screens', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    sqfliteFfiInit();
    final dir = Directory.systemTemp.createTempSync('masrofi_shots');
    final db = await t.runAsync(() => openAppDatabase(path: '${dir.path}/s.db', factory: databaseFactoryFfi));
    final app = AppState(Repository(db!));
    await t.runAsync(app.load);
    await t.pumpWidget(RepaintBoundary(key: _key, child: MasrofiApp(app: app)));
    await shot(t, '01_welcome');

    await t.runAsync(() => app.completeSetup(name: 'أحمد', currencyCode: 'AED', monthlyBudget: 400000, demo: true));
    await settle(t);
    await shot(t, '02_home');

    // add expense
    await t.tap(find.byIcon(Icons.add).first);
    await settle(t);
    await shot(t, '03_add_sheet');
    await tapText(t, 'إضافة مصروف');
    await t.enterText(find.byType(TextFormField).first, '85');
    await shot(t, '04_add_expense');
    // validation error
    await t.enterText(find.byType(TextFormField).first, '');
    await tapText(t, 'حفظ');
    await shot(t, '04b_add_expense_error');
    pop(t);
    await settle(t);

    await t.tap(find.byIcon(Icons.add).first);
    await settle(t);
    await tapText(t, 'إضافة دخل');
    await t.enterText(find.byType(TextFormField).first, '1000');
    await shot(t, '05_add_income');
    pop(t);
    await settle(t);

    await tapText(t, 'المعاملات');
    await shot(t, '06_transactions');
    await t.enterText(find.byType(TextField).first, 'سينما');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await shot(t, '06b_transactions_search');
    await t.enterText(find.byType(TextField).first, '');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tapText(t, 'الدخل');
    await shot(t, '06c_transactions_income');

    await tapText(t, 'التقارير');
    await shot(t, '07_reports_month');
    await tapText(t, 'الأسبوع');
    await shot(t, '07b_reports_week');
    await tapText(t, 'السنة');
    await shot(t, '07c_reports_year');

    await tapText(t, 'المزيد');
    await shot(t, '08_more');
    await tapText(t, 'الميزانية الشهرية');
    await shot(t, '09_budget');
    await tapText(t, 'تعديل الميزانية');
    await shot(t, '09b_edit_budget');
    pop(t);
    await settle(t);
    pop(t);
    await settle(t);
    await tapText(t, 'التصنيفات');
    await shot(t, '10_categories');
    await tapText(t, 'إضافة تصنيف جديد');
    await shot(t, '10b_category_sheet');
    await t.tapAt(const Offset(195, 60));
    await settle(t);
    pop(t);
    await settle(t);
    await tapText(t, 'أهدافي المالية');
    await shot(t, '11_goals');
    pop(t);
    await settle(t);
    await tapText(t, 'مظهر التطبيق');
    await shot(t, '12_appearance');
    await tapText(t, 'الوضع الداكن');
    await shot(t, '12b_appearance_dark');
    pop(t);
    await settle(t);
    await tapText(t, 'تصدير ونسخ احتياطي');
    await shot(t, '13_export');
    pop(t);
    await settle(t);
    await tapText(t, 'الرئيسية');
    await shot(t, '14_home_dark');
    await t.tap(find.byIcon(Icons.notifications_none_rounded));
    await settle(t);
    await shot(t, '15_notifications');
  });
}
