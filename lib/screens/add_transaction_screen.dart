import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../widgets/common.dart';

class AddTransactionScreen extends StatefulWidget {
  final String type; // 'expense' | 'income'
  final Txn? edit;
  const AddTransactionScreen({super.key, required this.type, this.edit});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  List<Category> _cats = [];
  int? _catId;
  late DateTime _date;
  String _payment = kPaymentMethods.first;
  bool _busy = false;
  bool _catError = false;

  bool get _isExpense => widget.type == 'expense';
  bool get _editing => widget.edit != null;

  @override
  void initState() {
    super.initState();
    _date = today();
    final e = widget.edit;
    if (e != null) {
      _amount.text = (e.amount / 100).toStringAsFixed(e.amount % 100 == 0 ? 0 : 2);
      _note.text = e.note;
      _date = parseIso(e.date);
      _catId = e.categoryId;
      if (e.payment.isNotEmpty) _payment = e.payment;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCats());
  }

  Future<void> _loadCats() async {
    final cats = await context.app.repo.categories(widget.type);
    if (!mounted) return;
    setState(() {
      _cats = cats;
      _catId ??= cats.isEmpty ? null : cats.first.id;
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today()) ? today() : _date,
      firstDate: DateTime(2000),
      lastDate: today(),
      locale: const Locale('ar'),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickOption(String title, List<String> options, String current, ValueChanged<String> onPick) async {
    final r = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.ac.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final o in options)
              ListTile(
                title: Text(o),
                trailing: o == current ? const Icon(Icons.check_circle, color: kGreen) : null,
                onTap: () => Navigator.pop(c, o),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (r != null) onPick(r);
  }

  Future<void> _save() async {
    final okForm = _form.currentState!.validate();
    if (_catId == null) {
      setState(() => _catError = true);
      return;
    }
    if (!okForm) return;
    setState(() => _busy = true);
    final app = context.app;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final amount = parseAmount(_amount.text)!;
    try {
      if (_editing) {
        await app.repo.updateTxn(widget.edit!.id,
            amount: amount,
            categoryId: _catId!,
            date: isoDate(_date),
            payment: _isExpense ? _payment : '',
            note: _note.text);
      } else {
        await app.repo.addTxn(
            type: widget.type,
            amount: amount,
            categoryId: _catId!,
            date: isoDate(_date),
            payment: _isExpense ? _payment : '',
            note: _note.text);
      }
      app.changed();
      var msg = _isExpense ? 'تم حفظ المصروف' : 'تم حفظ الدخل';
      if (_isExpense) {
        final now = today();
        final budget = await app.repo.budgetFor(monthKey(now));
        final spent = await app.repo.total('expense', isoDate(DateTime(now.year, now.month, 1)),
            isoDate(DateTime(now.year, now.month + 1, 0)));
        if (budget > 0 && spent > budget) msg = '$msg، لكنك تجاوزت ميزانية الشهر';
      }
      nav.pop();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } on ValidationError catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final app = context.app;
    final nav = Navigator.of(context);
    final ok = await confirm(context, 'حذف المعاملة', 'متأكد إنك عايز تحذف المعاملة دي؟',
        ok: 'حذف', danger: true);
    if (!ok) return;
    await app.repo.deleteTxn(widget.edit!.id);
    app.changed();
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    final title = _editing
        ? (_isExpense ? 'تعديل مصروف' : 'تعديل دخل')
        : (_isExpense ? 'إضافة مصروف' : 'إضافة دخل');
    Category? selected;
    for (final c in _cats) {
      if (c.id == _catId) selected = c;
    }
    return Scaffold(
      appBar: simpleAppBar(title, actions: [
        if (_editing)
          IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline, color: kRed)),
        if (!_editing) const SizedBox(width: 48),
      ]),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              if (_isExpense) ...[
                SizedBox(
                  height: 82,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _cats.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (c, i) {
                      final cat = _cats[i];
                      final sel = cat.id == _catId;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _catId = cat.id;
                          _catError = false;
                        }),
                        child: SizedBox(
                          width: 62,
                          child: Column(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: sel ? kGreen : ac.card,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: sel ? kGreen : ac.border),
                                ),
                                child: Icon(iconForCat(cat),
                                    color: sel ? Colors.white : ac.muted, size: 24),
                              ),
                              const SizedBox(height: 5),
                              Text(cat.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                                      color: sel ? context.textColor : ac.muted)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (_catError)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('اختر تصنيف', style: TextStyle(color: kRed, fontSize: 12)),
                  ),
                const SizedBox(height: 14),
              ],
              const FieldLabel('المبلغ'),
              TextFormField(
                controller: _amount,
                autofocus: !_editing,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]'))],
                decoration: InputDecoration(
                  hintText: '0.00',
                  suffixIcon: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Center(
                        widthFactor: 1,
                        child: Text(app.symbol, style: TextStyle(color: ac.muted, fontWeight: FontWeight.w600))),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'اكتب المبلغ';
                  if (parseAmount(v) == null) return 'اكتب مبلغ صحيح أكبر من صفر (حتى خانتين عشريتين)';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              const FieldLabel('التاريخ'),
              _SelectField(
                text: fmtDate(_date),
                icon: Icons.calendar_today_outlined,
                onTap: _pickDate,
              ),
              const SizedBox(height: 14),
              if (_isExpense) ...[
                const FieldLabel('طريقة الدفع'),
                _SelectField(
                  text: _payment,
                  icon: Icons.credit_card,
                  chevron: true,
                  onTap: () => _pickOption('طريقة الدفع', kPaymentMethods, _payment,
                      (v) => setState(() => _payment = v)),
                ),
              ] else ...[
                const FieldLabel('مصدر الدخل'),
                _SelectField(
                  text: selected?.name ?? '',
                  icon: Icons.work_outline,
                  chevron: true,
                  onTap: () => _pickOption(
                      'مصدر الدخل',
                      _cats.map((c) => c.name).toList(),
                      selected?.name ?? '',
                      (v) => setState(() => _catId = _cats.firstWhere((c) => c.name == v).id)),
                ),
              ],
              const SizedBox(height: 14),
              const FieldLabel('ملاحظة (اختياري)'),
              TextFormField(
                controller: _note,
                maxLines: 3,
                maxLength: 200,
                decoration: const InputDecoration(hintText: 'أضف ملاحظة...'),
              ),
              const SizedBox(height: 14),
              PrimaryButton(_busy ? '...' : 'حفظ', onPressed: _busy ? null : _save),
            ],
          ),
        ),
      ),
    );
  }

  IconData iconForCat(Category c) => kIconsLookup(c.icon);
}

IconData kIconsLookup(String key) => iconFor(key);

class _SelectField extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool chevron;
  final VoidCallback onTap;
  const _SelectField({required this.text, required this.icon, required this.onTap, this.chevron = false});

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: ac.field,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ac.border),
        ),
        child: Row(
          children: [
            if (chevron) Icon(Icons.keyboard_arrow_down, color: ac.muted, size: 20),
            if (chevron) const SizedBox(width: 6),
            Expanded(
                child: Text(text,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500))),
            Icon(icon, color: ac.muted, size: 20),
          ],
        ),
      ),
    );
  }
}
