# مصروفي (Masrofi)

تطبيق إدارة المصاريف الشخصية بالعربي (RTL) يعمل بالكامل **أوفلاين** على أندرويد.
Flutter + SQLite (sqflite). كل البيانات على الجهاز فقط.

## المميزات
- شاشة بداية + إعداد (الاسم، العملة، الميزانية، بيانات تجريبية اختيارية)
- الرئيسية: إجمالي المصاريف، الميزانية والمتبقي، رسم دائري للتصنيفات، آخر المعاملات
- إضافة / تعديل / حذف (مع تراجع) مصروف أو دخل، مع تحقق من المدخلات
- المعاملات: بحث، فلتر (الكل / المصاريف / الدخل)، سحب للحذف
- التصنيفات: إضافة وتعديل وحذف (المعاملات تنتقل لـ "أخرى")
- التقارير: أسبوع / شهر / سنة، رسم دائري ورسم أعمدة
- الميزانية الشهرية: المبلغ + نسبة كل تصنيف (المجموع 100%)
- الأهداف المالية، الإشعارات (تنبيهات الميزانية)، الوضع الداكن، اختيار العملة
- تصدير تقرير PDF (عربي) وCSV، نسخة احتياطية JSON واستعادتها

## لقطات الشاشة (من التطبيق الفعلي)

<img src="docs/screenshots/01_welcome.png" width="200">
<img src="docs/screenshots/02_home.png" width="200">
<img src="docs/screenshots/04_add_expense.png" width="200">
<img src="docs/screenshots/06_transactions.png" width="200">
<img src="docs/screenshots/07_reports_month.png" width="200">
<img src="docs/screenshots/09_budget.png" width="200">
<img src="docs/screenshots/10_categories.png" width="200">
<img src="docs/screenshots/12_appearance.png" width="200">
<img src="docs/screenshots/13_export.png" width="200">
<img src="docs/screenshots/14_home_dark.png" width="200">

## التحميل
[masrofi.apk](https://github.com/instinctai-dev/masrofi-expense-tracker/releases/download/latest/masrofi.apk) (أندرويد 7+). للبناء محليًا: `flutter pub get && flutter build apk --release`.

## البناء
GitHub Actions يبني APK ويرفعه على Release باسم `latest` (`masrofi.apk`) مع كل push على `main`.

```
flutter pub get
flutter test --exclude-tags screenshots
flutter build apk --release
```

لتوليد لقطات الشاشة محليًا: `flutter test --tags screenshots test/screenshots_test.dart` (تُحفظ في `screenshots/`).

> الـ APK موقّع بمفتاح debug الافتراضي (للتجربة والتثبيت المباشر، ليس للنشر على Google Play).
