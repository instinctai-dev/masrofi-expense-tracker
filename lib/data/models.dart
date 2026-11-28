class Category {
  final int id;
  final String name;
  final String type; // 'expense' | 'income'
  final String icon;
  final int color;
  final double budgetPercent;
  final int sort;

  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.budgetPercent,
    required this.sort,
  });

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as int,
        name: m['name'] as String,
        type: m['type'] as String,
        icon: m['icon'] as String,
        color: m['color'] as int,
        budgetPercent: (m['budget_percent'] as num).toDouble(),
        sort: m['sort'] as int,
      );
}

class Txn {
  final int id;
  final String type;
  final int amount;
  final int categoryId;
  final String date; // yyyy-MM-dd
  final String payment;
  final String note;
  final String catName;
  final String catIcon;
  final int catColor;

  const Txn({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.payment,
    required this.note,
    required this.catName,
    required this.catIcon,
    required this.catColor,
  });

  bool get isExpense => type == 'expense';

  factory Txn.fromMap(Map<String, Object?> m) => Txn(
        id: m['id'] as int,
        type: m['type'] as String,
        amount: m['amount'] as int,
        categoryId: m['category_id'] as int,
        date: m['date'] as String,
        payment: (m['payment_method'] as String?) ?? '',
        note: (m['note'] as String?) ?? '',
        catName: m['cat_name'] as String,
        catIcon: m['cat_icon'] as String,
        catColor: m['cat_color'] as int,
      );
}

class Goal {
  final int id;
  final String name;
  final int target;
  final int saved;
  final String? deadline;

  const Goal({
    required this.id,
    required this.name,
    required this.target,
    required this.saved,
    this.deadline,
  });

  double get progress => target == 0 ? 0 : (saved / target).clamp(0.0, 1.0);
  bool get reached => saved >= target;

  factory Goal.fromMap(Map<String, Object?> m) => Goal(
        id: m['id'] as int,
        name: m['name'] as String,
        target: m['target'] as int,
        saved: m['saved'] as int,
        deadline: m['deadline'] as String?,
      );
}

class CategoryTotal {
  final Category category;
  final int total;
  const CategoryTotal(this.category, this.total);
}
