import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../core/format.dart';
import 'models.dart';

class ValidationError implements Exception {
  final String message;
  ValidationError(this.message);
  @override
  String toString() => message;
}

class Repository {
  final Database db;
  Repository(this.db);

  static const _txSelect = '''
    SELECT t.*, c.name AS cat_name, c.icon AS cat_icon, c.color AS cat_color
    FROM transactions t JOIN categories c ON c.id = t.category_id
  ''';

  // ---------------------------------------------------------------- settings
  Future<String?> getSetting(String key) async {
    final r = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    return r.isEmpty ? null : r.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, String>> allSettings() async {
    final r = await db.query('settings');
    return {for (final m in r) m['key'] as String: m['value'] as String};
  }

  // -------------------------------------------------------------- categories
  Future<List<Category>> categories(String type) async {
    final r = await db.query('categories',
        where: 'type = ?', whereArgs: [type], orderBy: 'sort, id');
    return r.map(Category.fromMap).toList();
  }

  Future<int> addCategory(
      {required String name,
      required String type,
      required String icon,
      required int color}) async {
    final n = name.trim();
    if (n.isEmpty) throw ValidationError('اكتب اسم التصنيف');
    if (n.length > 30) throw ValidationError('اسم التصنيف طويل (الحد 30 حرف)');
    final dup = await db.query('categories',
        where: 'name = ? AND type = ?', whereArgs: [n, type]);
    if (dup.isNotEmpty) throw ValidationError('التصنيف موجود بالفعل');
    final maxSort = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT MAX(sort) FROM categories WHERE type = ?', [type])) ??
        0;
    return db.insert('categories', {
      'name': n,
      'type': type,
      'icon': icon,
      'color': color,
      'budget_percent': 0,
      'sort': maxSort + 1,
    });
  }

  Future<void> updateCategory(int id,
      {required String name, required String icon, required int color}) async {
    final n = name.trim();
    if (n.isEmpty) throw ValidationError('اكتب اسم التصنيف');
    if (n.length > 30) throw ValidationError('اسم التصنيف طويل (الحد 30 حرف)');
    final cur = await db.query('categories', where: 'id = ?', whereArgs: [id]);
    if (cur.isEmpty) throw ValidationError('التصنيف غير موجود');
    final dup = await db.query('categories',
        where: 'name = ? AND type = ? AND id <> ?',
        whereArgs: [n, cur.first['type'], id]);
    if (dup.isNotEmpty) throw ValidationError('التصنيف موجود بالفعل');
    await db.update('categories', {'name': n, 'icon': icon, 'color': color},
        where: 'id = ?', whereArgs: [id]);
  }

  /// Deletes a category. Its transactions move to "أخرى" of the same type and
  /// its budget share is added to "أخرى". "أخرى" itself cannot be deleted.
  Future<void> deleteCategory(int id) async {
    await db.transaction((txn) async {
      final cur = await txn.query('categories', where: 'id = ?', whereArgs: [id]);
      if (cur.isEmpty) return;
      final type = cur.first['type'] as String;
      final other = await txn.query('categories',
          where: "name = 'أخرى' AND type = ?", whereArgs: [type]);
      if (other.isEmpty) throw ValidationError('تعذر العثور على تصنيف "أخرى"');
      final otherId = other.first['id'] as int;
      if (otherId == id) {
        throw ValidationError('تصنيف "أخرى" أساسي ولا يمكن حذفه');
      }
      await txn.update('transactions', {'category_id': otherId},
          where: 'category_id = ?', whereArgs: [id]);
      final pct = (cur.first['budget_percent'] as num).toDouble();
      if (pct > 0) {
        await txn.rawUpdate(
            'UPDATE categories SET budget_percent = budget_percent + ? WHERE id = ?',
            [pct, otherId]);
      }
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> setBudgetPercents(Map<int, double> percents) async {
    var sum = 0.0;
    for (final v in percents.values) {
      if (v < 0 || v > 100) throw ValidationError('النسبة لازم تكون بين 0 و 100');
      sum += v;
    }
    if ((sum - 100).abs() > 0.01) {
      throw ValidationError('مجموع النسب لازم يساوي 100% (الحالي ${sum.toStringAsFixed(1)}%)');
    }
    await db.transaction((txn) async {
      for (final e in percents.entries) {
        await txn.update('categories', {'budget_percent': e.value},
            where: 'id = ?', whereArgs: [e.key]);
      }
    });
  }

  // ------------------------------------------------------------ transactions
  void _validateTxn(String type, int amount, String date, String note) {
    if (type != 'expense' && type != 'income') throw ValidationError('نوع غير صحيح');
    if (amount <= 0) throw ValidationError('اكتب مبلغ صحيح أكبر من صفر');
    if (amount > 99999999999) throw ValidationError('المبلغ كبير جدًا');
    try {
      parseIso(date);
    } catch (_) {
      throw ValidationError('تاريخ غير صحيح');
    }
    if (note.length > 200) throw ValidationError('الملاحظة طويلة (الحد 200 حرف)');
  }

  Future<int> addTxn({
    required String type,
    required int amount,
    required int categoryId,
    required String date,
    String payment = '',
    String note = '',
  }) async {
    _validateTxn(type, amount, date, note);
    return db.insert('transactions', {
      'type': type,
      'amount': amount,
      'category_id': categoryId,
      'date': date,
      'payment_method': payment,
      'note': note.trim(),
    });
  }

  Future<void> updateTxn(
    int id, {
    required int amount,
    required int categoryId,
    required String date,
    String payment = '',
    String note = '',
  }) async {
    final cur = await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    if (cur.isEmpty) throw ValidationError('المعاملة غير موجودة');
    _validateTxn(cur.first['type'] as String, amount, date, note);
    await db.update(
        'transactions',
        {
          'amount': amount,
          'category_id': categoryId,
          'date': date,
          'payment_method': payment,
          'note': note.trim(),
        },
        where: 'id = ?',
        whereArgs: [id]);
  }

  Future<void> deleteTxn(int id) =>
      db.delete('transactions', where: 'id = ?', whereArgs: [id]);

  Future<Txn?> txn(int id) async {
    final r = await db.rawQuery('$_txSelect WHERE t.id = ?', [id]);
    return r.isEmpty ? null : Txn.fromMap(r.first);
  }

  /// Re-inserts a deleted transaction (used for undo).
  Future<void> restoreTxn(Txn t) async {
    await db.insert('transactions', {
      'id': t.id,
      'type': t.type,
      'amount': t.amount,
      'category_id': t.categoryId,
      'date': t.date,
      'payment_method': t.payment,
      'note': t.note,
    });
  }

  Future<List<Txn>> txns({
    String? type,
    String? query,
    String? from,
    String? to,
    int? limit,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (type != null) {
      where.add('t.type = ?');
      args.add(type);
    }
    if (from != null) {
      where.add('t.date >= ?');
      args.add(from);
    }
    if (to != null) {
      where.add('t.date <= ?');
      args.add(to);
    }
    final q = query?.trim() ?? '';
    if (q.isNotEmpty) {
      where.add("(t.note LIKE ? ESCAPE '\\' OR c.name LIKE ? ESCAPE '\\' OR t.payment_method LIKE ? ESCAPE '\\')");
      final like = '%${q.replaceAll('\\', '\\\\').replaceAll('%', '\\%').replaceAll('_', '\\_')}%';
      args.addAll([like, like, like]);
    }
    final sql = StringBuffer(_txSelect);
    if (where.isNotEmpty) sql.write(' WHERE ${where.join(' AND ')}');
    sql.write(' ORDER BY t.date DESC, t.id DESC');
    if (limit != null) sql.write(' LIMIT $limit');
    final r = await db.rawQuery(sql.toString(), args);
    return r.map(Txn.fromMap).toList();
  }

  // -------------------------------------------------------------- aggregates
  Future<int> total(String type, String from, String to) async {
    final r = await db.rawQuery(
        'SELECT COALESCE(SUM(amount),0) AS s FROM transactions WHERE type = ? AND date >= ? AND date <= ?',
        [type, from, to]);
    return (r.first['s'] as num).toInt();
  }

  Future<List<CategoryTotal>> totalsByCategory(
      String type, String from, String to) async {
    final cats = await categories(type);
    final r = await db.rawQuery(
        'SELECT category_id, SUM(amount) AS s FROM transactions WHERE type = ? AND date >= ? AND date <= ? GROUP BY category_id',
        [type, from, to]);
    final sums = {
      for (final m in r) m['category_id'] as int: (m['s'] as num).toInt()
    };
    return cats.map((c) => CategoryTotal(c, sums[c.id] ?? 0)).toList();
  }

  Future<Map<String, int>> totalsByDate(
      String type, String from, String to) async {
    final r = await db.rawQuery(
        'SELECT date, SUM(amount) AS s FROM transactions WHERE type = ? AND date >= ? AND date <= ? GROUP BY date',
        [type, from, to]);
    return {for (final m in r) m['date'] as String: (m['s'] as num).toInt()};
  }

  // ------------------------------------------------------------------ budget
  /// Budget for [month] (yyyy-MM). Falls back to the latest earlier month.
  Future<int> budgetFor(String month) async {
    final r = await db.rawQuery(
        'SELECT amount FROM budgets WHERE month <= ? ORDER BY month DESC LIMIT 1',
        [month]);
    if (r.isEmpty) return 0;
    return (r.first['amount'] as num).toInt();
  }

  Future<void> setBudget(String month, int amount) async {
    if (amount < 0) throw ValidationError('الميزانية لا يمكن أن تكون سالبة');
    if (amount > 99999999999) throw ValidationError('المبلغ كبير جدًا');
    await db.insert('budgets', {'month': month, 'amount': amount},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ------------------------------------------------------------------- goals
  Future<List<Goal>> goals() async {
    final r = await db.query('goals', orderBy: 'id DESC');
    return r.map(Goal.fromMap).toList();
  }

  Future<void> addGoal(String name, int target, {String? deadline, int saved = 0}) async {
    final n = name.trim();
    if (n.isEmpty) throw ValidationError('اكتب اسم الهدف');
    if (n.length > 40) throw ValidationError('اسم الهدف طويل');
    if (target <= 0) throw ValidationError('اكتب مبلغ هدف صحيح');
    await db.insert('goals', {
      'name': n,
      'target': target,
      'saved': saved,
      'deadline': deadline,
    });
  }

  Future<void> addToGoal(int id, int amount) async {
    if (amount <= 0) throw ValidationError('اكتب مبلغ صحيح');
    await db.rawUpdate('UPDATE goals SET saved = saved + ? WHERE id = ?', [amount, id]);
  }

  Future<void> deleteGoal(int id) =>
      db.delete('goals', where: 'id = ?', whereArgs: [id]);

  // ------------------------------------------------------------- demo / data
  Future<void> clearAllData() async {
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('goals');
      await txn.delete('budgets');
    });
  }

  /// Inserts demo data relative to [now]. Idempotent only after clearAllData.
  Future<void> seedDemo({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final t0 = DateTime(n.year, n.month, n.day);
    final exp = {for (final c in await categories('expense')) c.name: c.id};
    final inc = {for (final c in await categories('income')) c.name: c.id};

    // This month: totals Food 850, Transport 530, Shopping 520,
    // Entertainment 260, Bills 190, Other 100 = 2,450.
    final thisMonth = <List<Object>>[
      ['الطعام', 85, 'مطعم', 'بطاقة بنكية'],
      ['الطعام', 140, 'سوبر ماركت', 'بطاقة بنكية'],
      ['الطعام', 95, 'غداء مع الأصحاب', 'نقدًا'],
      ['الطعام', 210, 'تسوق أسبوعي', 'بطاقة بنكية'],
      ['الطعام', 120, 'عشاء', 'محفظة إلكترونية'],
      ['الطعام', 200, 'مخبز وحلويات', 'نقدًا'],
      ['المواصلات', 120, 'محطة وقود', 'بطاقة بنكية'],
      ['المواصلات', 150, 'أوبر', 'محفظة إلكترونية'],
      ['المواصلات', 260, 'بنزين', 'بطاقة بنكية'],
      ['المشتريات', 350, 'تسوق إلكتروني', 'بطاقة بنكية'],
      ['المشتريات', 170, 'ملابس', 'بطاقة بنكية'],
      ['الترفيه', 160, 'سينما', 'بطاقة بنكية'],
      ['الترفيه', 100, 'ألعاب', 'محفظة إلكترونية'],
      ['الفواتير', 100, 'اشتراك نت', 'تحويل بنكي'],
      ['الفواتير', 90, 'فاتورة كهرباء', 'تحويل بنكي'],
      ['أخرى', 100, 'متفرقات', 'نقدًا'],
    ];
    final batch = db.batch();
    final todayDay = t0.day;
    for (var i = 0; i < thisMonth.length; i++) {
      final r = thisMonth[i];
      final day = 1 + (i * 5 + 3) % todayDay;
      final d = DateTime(t0.year, t0.month, day);
      batch.insert('transactions', {
        'type': 'expense',
        'amount': (r[1] as int) * 100,
        'category_id': exp[r[0] as String],
        'date': isoDate(d),
        'payment_method': r[3],
        'note': r[2],
      });
    }
    // Make sure there is something "today" and "yesterday" for the home list.
    batch.insert('transactions', {
      'type': 'income',
      'amount': 1000 * 100,
      'category_id': inc['مكافأة'],
      'date': isoDate(DateTime(t0.year, t0.month, 1)),
      'payment_method': 'تحويل بنكي',
      'note': 'مكافأة',
    });
    batch.insert('transactions', {
      'type': 'income',
      'amount': 6500 * 100,
      'category_id': inc['راتب'],
      'date': isoDate(DateTime(t0.year, t0.month, 1)),
      'payment_method': 'تحويل بنكي',
      'note': 'راتب الشهر',
    });
    // Previous five months.
    for (var k = 1; k <= 5; k++) {
      final m = DateTime(t0.year, t0.month - k, 1);
      final scale = [92, 105, 88, 110, 97][k - 1];
      final names = exp.keys.toList();
      for (var i = 0; i < names.length; i++) {
        final base = [800, 500, 450, 250, 190, 100][i];
        batch.insert('transactions', {
          'type': 'expense',
          'amount': (base * scale ~/ 100) * 100,
          'category_id': exp[names[i]],
          'date': isoDate(DateTime(m.year, m.month, 3 + i * 4)),
          'payment_method': 'بطاقة بنكية',
          'note': '',
        });
      }
      batch.insert('transactions', {
        'type': 'income',
        'amount': 6500 * 100,
        'category_id': inc['راتب'],
        'date': isoDate(DateTime(m.year, m.month, 1)),
        'payment_method': 'تحويل بنكي',
        'note': 'راتب الشهر',
      });
    }
    batch.insert('budgets', {
      'month': monthKey(DateTime(t0.year, t0.month - 5, 1)),
      'amount': 4000 * 100,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    batch.insert('goals', {
      'name': 'سفر الصيف',
      'target': 15000 * 100,
      'saved': 6200 * 100,
      'deadline': isoDate(DateTime(t0.year, t0.month + 6, 1)),
    });
    batch.insert('goals', {
      'name': 'صندوق الطوارئ',
      'target': 20000 * 100,
      'saved': 4500 * 100,
      'deadline': null,
    });
    await batch.commit(noResult: true);
  }

  // ------------------------------------------------------------ export/import
  Future<String> exportJson() async {
    final data = <String, Object?>{
      'app': 'masrofi',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'categories': await db.query('categories'),
      'transactions': await db.query('transactions'),
      'budgets': await db.query('budgets'),
      'goals': await db.query('goals'),
      'settings': await db.query('settings'),
    };
    return const JsonEncoder.withIndent(' ').convert(data);
  }

  /// Replaces all data with the content of a backup made by [exportJson].
  Future<void> importJson(String json) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } catch (_) {
      throw ValidationError('النص مش نسخة احتياطية صحيحة');
    }
    if (decoded is! Map || decoded['app'] != 'masrofi') {
      throw ValidationError('النص مش نسخة احتياطية من التطبيق');
    }
    final doc = decoded;
    List<Map<String, Object?>> rows(String k) =>
        ((doc[k] as List?) ?? const [])
            .map((e) => Map<String, Object?>.from(e as Map))
            .toList();
    final cats = rows('categories');
    if (cats.isEmpty) throw ValidationError('النسخة الاحتياطية ناقصة');
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('goals');
      await txn.delete('budgets');
      await txn.delete('categories');
      for (final r in cats) {
        await txn.insert('categories', r);
      }
      for (final r in rows('transactions')) {
        await txn.insert('transactions', r);
      }
      for (final r in rows('budgets')) {
        await txn.insert('budgets', r);
      }
      for (final r in rows('goals')) {
        await txn.insert('goals', r);
      }
      for (final r in rows('settings')) {
        await txn.insert('settings', r,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
