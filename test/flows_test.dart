import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofi/app.dart';
import 'package:masrofi/core/format.dart';
import 'package:masrofi/data/db.dart';
import 'package:masrofi/data/repository.dart';
import 'package:masrofi/state/app_state.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_fonts.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> tapText(WidgetTester t, String text, {int index = 0}) async {
  await t.tap(find.text(text).at(index));
  await settle(t);
}

void pop(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).last).pop();

Future<void> flush(WidgetTester t) => t.pump(const Duration(seconds: 12));

Future<(AppState, Repository)> boot(WidgetTester t, {bool demo = false}) async {
  await t.runAsync(loadFonts);
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  sqfliteFfiInit();
  final dir = Directory.systemTemp.createTempSync('masrofi_flow');
  final db = await t.runAsync(() => openAppDatabase(path: '${dir.path}/f.db', factory: databaseFactoryFfi));
  final repo = Repository(db!);
  final app = AppState(repo);
  await t.runAsync(app.load);
  await t.pumpWidget(MasrofiApp(app: app));
  await t.runAsync(() => app.completeSetup(name: 'منى', currencyCode: 'EGP', monthlyBudget: 100000, demo: demo));
  await settle(t);
  return (app, repo);
}

void main() {
  testWidgets('welcome -> setup -> home', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    sqfliteFfiInit();
    final dir = Directory.systemTemp.createTempSync('masrofi_flow');
    final db = await t.runAsync(() => openAppDatabase(path: '${dir.path}/w.db', factory: databaseFactoryFfi));
    final app = AppState(Repository(db!));
    await t.runAsync(app.load);
    await t.pumpWidget(MasrofiApp(app: app));
    await settle(t);
    expect(find.text('ابدأ الآن'), findsOneWidget);
    await tapText(t, 'ابدأ الآن');
    // empty name is rejected
    await tapText(t, 'ابدأ');
    expect(find.text('اكتب اسمك'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'سارة');
    await tapText(t, 'ابدأ');
    expect(find.text('مرحباً، سارة'), findsOneWidget);
    expect(find.text('لا توجد معاملات بعد'), findsOneWidget); // empty state (demo off? default on)
  }, skip: true);

  testWidgets('add expense saves to SQLite and shows on home; validation works', (t) async {
    final (app, repo) = await boot(t);
    expect(find.text('مرحباً، منى'), findsOneWidget);
    expect(find.text('لا توجد معاملات بعد'), findsOneWidget);

    await t.tap(find.byIcon(Icons.add).first);
    await settle(t);
    await tapText(t, 'إضافة مصروف');
    // invalid amount
    await t.enterText(find.byType(TextFormField).first, '0');
    await tapText(t, 'حفظ');
    expect(find.textContaining('اكتب مبلغ صحيح'), findsOneWidget);
    // valid
    await t.enterText(find.byType(TextFormField).first, '85.5');
    await tapText(t, 'المواصلات');
    await t.enterText(find.byType(TextFormField).last, 'تاكسي');
    await tapText(t, 'حفظ');
    final rows = await t.runAsync(() => repo.txns());
    expect(rows!.length, 1);
    expect(rows.first.amount, 8550);
    expect(rows.first.catName, 'المواصلات');
    expect(rows.first.note, 'تاكسي');
    expect(rows.first.payment, 'بطاقة بنكية');
    expect(find.text('تاكسي'), findsOneWidget);
    expect(find.textContaining('85.50'), findsWidgets);
    app.changed();
    await flush(t);
  });

  testWidgets('edit + delete with undo from transactions screen', (t) async {
    final (_, repo) = await boot(t, demo: true);
    await tapText(t, 'المعاملات');
    final before = (await t.runAsync(() => repo.txns()))!.length;
    expect(before, greaterThan(10));
    // search
    await t.enterText(find.byType(TextField).first, 'سينما');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await settle(t);
    expect(find.text('سينما'), findsNWidgets(2)); // search box + result
    await t.enterText(find.byType(TextField).first, 'zzzz');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await settle(t);
    expect(find.text('مفيش نتائج للبحث'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'سينما');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await settle(t);
    // edit amount
    await t.tap(find.text('سينما').last);
    await settle(t);
    await t.enterText(find.byType(TextFormField).first, '200');
    await tapText(t, 'حفظ');
    final cinema = (await t.runAsync(() => repo.txns(query: 'سينما')))!.single;
    expect(cinema.amount, 20000);
    // swipe to delete then undo
    await t.drag(find.text('سينما').last, const Offset(-600, 0));
    await settle(t);
    expect((await t.runAsync(() => repo.txns()))!.length, before - 1);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('تم حذف المعاملة'), findsOneWidget);
    t.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await settle(t);
    expect((await t.runAsync(() => repo.txns()))!.length, before);
    await flush(t);
  });

  testWidgets('budget edit rejects invalid sum, accepts 100%', (t) async {
    final (_, repo) = await boot(t, demo: true);
    await tapText(t, 'المزيد');
    await tapText(t, 'الميزانية الشهرية');
    await tapText(t, 'تعديل الميزانية');
    final fields = find.byType(TextField);
    await t.enterText(fields.at(1), '50'); // first category 30 -> 50 => sum 120
    await settle(t);
    await tapText(t, 'حفظ');
    expect(find.textContaining('لازم'), findsWidgets);
    await t.enterText(fields.at(1), '30');
    await t.enterText(fields.at(0), '5000');
    await settle(t);
    await tapText(t, 'حفظ');
    final b = await t.runAsync(() => repo.budgetFor(monthKey(today())));
    expect(b, 500000);
  });

  testWidgets('theme switch persists', (t) async {
    final (app, repo) = await boot(t);
    await tapText(t, 'المزيد');
    await tapText(t, 'مظهر التطبيق');
    await tapText(t, 'الوضع الداكن');
    expect(app.themeMode, ThemeMode.dark);
    expect(await t.runAsync(() => repo.getSetting('theme')), 'dark');
  });

  testWidgets('logout returns to welcome and data is kept', (t) async {
    final (_, repo) = await boot(t, demo: true);
    await tapText(t, 'المزيد');
    await tapText(t, 'تسجيل الخروج');
    await tapText(t, 'خروج');
    expect(find.text('ابدأ الآن'), findsOneWidget);
    expect((await t.runAsync(() => repo.txns()))!.isNotEmpty, isTrue);
    await tapText(t, 'ابدأ الآن');
    expect(find.text('مرحباً، منى'), findsOneWidget);
  });
}
