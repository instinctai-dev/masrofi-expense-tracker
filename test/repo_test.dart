import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofi/core/format.dart';
import 'package:masrofi/data/db.dart';
import 'package:masrofi/data/repository.dart';
import 'package:masrofi/services/export_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

int _n = 0;
Future<Repository> newRepo() async {
  sqfliteFfiInit();
  final dir = Directory.systemTemp.createTempSync('masrofi_test');
  final db = await openAppDatabase(path: '${dir.path}/t${_n++}.db', factory: databaseFactoryFfi);
  return Repository(db);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseAmount', () {
    test('valid', () {
      expect(parseAmount('85'), 8500);
      expect(parseAmount('85.5'), 8550);
      expect(parseAmount('1,200'), 120000);
      expect(parseAmount('٨٥٫٢٥'), 8525);
      expect(parseAmount('0', allowZero: true), 0);
    });
    test('invalid', () {
      expect(parseAmount(''), isNull);
      expect(parseAmount('0'), isNull);
      expect(parseAmount('-5'), isNull);
      expect(parseAmount('abc'), isNull);
      expect(parseAmount('1.234'), isNull);
      expect(parseAmount('12.'), isNull);
    });
    test('fmt', () {
      expect(fmtNum(245000), '2,450');
      expect(fmtNum(8550), '85.50');
    });
  });

  group('repository', () {
    late Repository repo;
    setUp(() async => repo = await newRepo());

    test('default categories', () async {
      final e = await repo.categories('expense');
      final i = await repo.categories('income');
      expect(e.length, 6);
      expect(i.length, 5);
      expect(e.fold<double>(0, (a, c) => a + c.budgetPercent), 100);
    });

    test('txn CRUD + validation', () async {
      final cat = (await repo.categories('expense')).first;
      expect(() => repo.addTxn(type: 'expense', amount: 0, categoryId: cat.id, date: '2026-01-01'),
          throwsA(isA<ValidationError>()));
      expect(() => repo.addTxn(type: 'expense', amount: 100, categoryId: cat.id, date: 'bad'),
          throwsA(isA<ValidationError>()));
      final id = await repo.addTxn(
          type: 'expense', amount: 8500, categoryId: cat.id, date: '2026-01-05', note: 'مطعم');
      var t = (await repo.txn(id))!;
      expect(t.amount, 8500);
      expect(t.catName, cat.name);
      await repo.updateTxn(id, amount: 9000, categoryId: cat.id, date: '2026-01-06', note: 'غداء');
      t = (await repo.txn(id))!;
      expect(t.amount, 9000);
      expect(t.note, 'غداء');
      final found = await repo.txns(query: 'غداء');
      expect(found.length, 1);
      expect((await repo.txns(query: '%')).length, 0); // % is escaped
      await repo.deleteTxn(id);
      expect(await repo.txn(id), isNull);
      await repo.restoreTxn(t);
      expect((await repo.txn(id))!.note, 'غداء');
    });

    test('foreign key enforced', () async {
      expect(() => repo.addTxn(type: 'expense', amount: 100, categoryId: 9999, date: '2026-01-01'),
          throwsA(anything));
    });

    test('seed demo matches design numbers', () async {
      final now = DateTime(2026, 11, 28);
      await repo.seedDemo(now: now);
      final from = isoDate(DateTime(2026, 11, 1));
      final to = isoDate(DateTime(2026, 11, 30));
      expect(await repo.total('expense', from, to), 245000);
      final cats = await repo.totalsByCategory('expense', from, to);
      final m = {for (final c in cats) c.category.name: c.total};
      expect(m['الطعام'], 85000);
      expect(m['المواصلات'], 53000);
      expect(await repo.budgetFor('2026-11'), 400000);
      expect(await repo.budgetFor('2026-06'), 400000); // carried forward
      expect(await repo.budgetFor('2026-05'), 0);
      expect((await repo.goals()).length, 2);
    });

    test('seed works early in the month', () async {
      await repo.seedDemo(now: DateTime(2026, 3, 1));
      final all = await repo.txns();
      expect(all.every((t) => t.date.compareTo('2026-03-01') <= 0), isTrue);
    });

    test('budget percents must sum to 100', () async {
      final cats = await repo.categories('expense');
      final ok = {for (final c in cats) c.id: 100 / cats.length};
      expect(() => repo.setBudgetPercents({for (final c in cats) c.id: 10.0}),
          throwsA(isA<ValidationError>()));
      await repo.setBudgetPercents(ok);
    });

    test('category add/dup/delete reassigns', () async {
      final id = await repo.addCategory(name: 'صحة', type: 'expense', icon: 'health', color: 0xFFEF4444);
      expect(() => repo.addCategory(name: 'صحة', type: 'expense', icon: 'health', color: 1),
          throwsA(isA<ValidationError>()));
      expect(() => repo.addCategory(name: '  ', type: 'expense', icon: 'health', color: 1),
          throwsA(isA<ValidationError>()));
      final t = await repo.addTxn(type: 'expense', amount: 5000, categoryId: id, date: '2026-01-01');
      await repo.deleteCategory(id);
      expect((await repo.txn(t))!.catName, 'أخرى');
      final other = (await repo.categories('expense')).firstWhere((c) => c.name == 'أخرى');
      expect(() => repo.deleteCategory(other.id), throwsA(isA<ValidationError>()));
    });

    test('goals', () async {
      await repo.addGoal('سفر', 100000);
      var g = (await repo.goals()).first;
      await repo.addToGoal(g.id, 25000);
      g = (await repo.goals()).first;
      expect(g.saved, 25000);
      expect(g.progress, 0.25);
      expect(() => repo.addGoal('', 1), throwsA(isA<ValidationError>()));
      await repo.deleteGoal(g.id);
      expect(await repo.goals(), isEmpty);
    });

    test('export/import roundtrip', () async {
      await repo.seedDemo(now: DateTime(2026, 11, 28));
      await repo.setSetting('name', 'منى');
      final json = await repo.exportJson();
      final before = (await repo.txns()).length;
      final other = await newRepo();
      await other.importJson(json);
      expect((await other.txns()).length, before);
      expect(await other.getSetting('name'), 'منى');
      expect((await other.goals()).length, 2);
      expect(() => other.importJson('not json'), throwsA(isA<ValidationError>()));
      expect(() => other.importJson('{"app":"other"}'), throwsA(isA<ValidationError>()));
      // failed import leaves data intact
      expect((await other.txns()).length, before);
    });

    test('csv escapes and neutralises formulas', () async {
      final cat = (await repo.categories('expense')).first;
      await repo.addTxn(
          type: 'expense', amount: 1050, categoryId: cat.id, date: '2026-01-01', note: '=HYPERLINK("x"),y');
      final csv = buildCsv(await repo.txns());
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('10.50'));
      expect(csv, contains('"\'=HYPERLINK(""x""),y"'));
    });

    test('pdf renders', () async {
      await repo.seedDemo(now: DateTime.now());
      final fonts = PdfFonts(
        File('assets/fonts/NotoSansArabic-Regular.ttf').readAsBytesSync(),
        File('assets/fonts/NotoSansArabic-Bold.ttf').readAsBytesSync(),
        File('assets/fonts/NotoSans-Regular.ttf').readAsBytesSync(),
        File('assets/fonts/NotoSans-Bold.ttf').readAsBytesSync(),
      );
      final data = await collectReport(repo, ExportRange.presets(DateTime.now())[3], 'AED');
      final bytes = await buildPdf(data, fonts);
      expect(bytes.length, greaterThan(2000));
      File('/tmp/masrofi_report.pdf').writeAsBytesSync(bytes);
    });
  });
}
