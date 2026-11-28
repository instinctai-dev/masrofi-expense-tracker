import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/repository.dart';

class CurrencyInfo {
  final String code;
  final String symbol;
  final String name;
  const CurrencyInfo(this.code, this.symbol, this.name);
}

const List<CurrencyInfo> kCurrencies = [
  CurrencyInfo('AED', 'د.إ', 'درهم إماراتي'),
  CurrencyInfo('EGP', 'ج.م', 'جنيه مصري'),
  CurrencyInfo('SAR', 'ر.س', 'ريال سعودي'),
  CurrencyInfo('KWD', 'د.ك', 'دينار كويتي'),
  CurrencyInfo('USD', '\$', 'دولار أمريكي'),
  CurrencyInfo('EUR', '€', 'يورو'),
];

const List<String> kPaymentMethods = [
  'بطاقة بنكية',
  'نقدًا',
  'محفظة إلكترونية',
  'تحويل بنكي',
];

class AppState extends ChangeNotifier {
  final Repository repo;
  AppState(this.repo);

  String name = 'أحمد';
  String currencyCode = 'AED';
  ThemeMode themeMode = ThemeMode.light;
  bool alertsEnabled = true;
  bool inSession = false;
  bool profileExists = false;
  bool loaded = false;

  CurrencyInfo get currency =>
      kCurrencies.firstWhere((c) => c.code == currencyCode, orElse: () => kCurrencies.first);
  String get symbol => currency.symbol;

  // LRE/PDF marks keep the visual order "number then symbol" like the design.
  String money(int minor) => '\u202A${fmtMoney(minor, symbol)}\u202C';

  Future<void> load() async {
    final s = await repo.allSettings();
    name = s['name'] ?? 'أحمد';
    currencyCode = s['currency'] ?? 'AED';
    themeMode = s['theme'] == 'dark' ? ThemeMode.dark : ThemeMode.light;
    alertsEnabled = (s['alerts'] ?? '1') == '1';
    profileExists = s['profile'] == '1';
    inSession = s['session'] == '1' && profileExists;
    loaded = true;
    notifyListeners();
  }

  /// Call after any data change so live screens reload.
  void changed() => notifyListeners();

  Future<void> completeSetup({
    required String name,
    required String currencyCode,
    required int monthlyBudget,
    required bool demo,
  }) async {
    final n = name.trim();
    if (n.isEmpty) throw ValidationError('اكتب اسمك');
    if (n.length > 30) throw ValidationError('الاسم طويل');
    await repo.setSetting('name', n);
    await repo.setSetting('currency', currencyCode);
    await repo.setSetting('profile', '1');
    await repo.setSetting('session', '1');
    await repo.clearAllData();
    if (demo) await repo.seedDemo();
    await repo.setBudget(monthKey(today()), monthlyBudget);
    await load();
  }

  Future<void> enterApp() async {
    await repo.setSetting('session', '1');
    await load();
  }

  Future<void> leaveSession() async {
    await repo.setSetting('session', '0');
    await load();
  }

  Future<void> setName(String v) async {
    final n = v.trim();
    if (n.isEmpty) throw ValidationError('اكتب اسمك');
    if (n.length > 30) throw ValidationError('الاسم طويل');
    await repo.setSetting('name', n);
    name = n;
    notifyListeners();
  }

  Future<void> setCurrency(String code) async {
    await repo.setSetting('currency', code);
    currencyCode = code;
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode m) async {
    await repo.setSetting('theme', m == ThemeMode.dark ? 'dark' : 'light');
    themeMode = m;
    notifyListeners();
  }

  Future<void> setAlerts(bool v) async {
    await repo.setSetting('alerts', v ? '1' : '0');
    alertsEnabled = v;
    notifyListeners();
  }
}
