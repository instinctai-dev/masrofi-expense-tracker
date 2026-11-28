import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/repository.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../widgets/common.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _budget = TextEditingController(text: '4000');
  String _currency = 'AED';
  bool _demo = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final app = context.app;
    final nav = Navigator.of(context);
    try {
      await app.completeSetup(
        name: _name.text,
        currencyCode: _currency,
        monthlyBudget: parseAmount(_budget.text, allowZero: true) ?? 0,
        demo: _demo,
      );
      nav.popUntil((r) => r.isFirst);
    } on ValidationError catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return Scaffold(
      appBar: simpleAppBar('إعداد التطبيق'),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('أهلاً بيك 👋',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('كل بياناتك بتتحفظ على جهازك فقط، ومفيش حاجة بتحتاج إنترنت.',
                  style: TextStyle(color: ac.muted, height: 1.6)),
              const SizedBox(height: 22),
              const FieldLabel('اسمك'),
              TextFormField(
                controller: _name,
                maxLength: 30,
                decoration: const InputDecoration(hintText: 'مثال: أحمد', counterText: ''),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'اكتب اسمك' : null,
              ),
              const SizedBox(height: 10),
              const FieldLabel('العملة'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in kCurrencies)
                    ChoiceChip(
                      label: Text('${c.symbol}  ${c.name}'),
                      selected: _currency == c.code,
                      selectedColor: ac.softGreen,
                      onSelected: (_) => setState(() => _currency = c.code),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const FieldLabel('الميزانية الشهرية'),
              TextFormField(
                controller: _budget,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(hintText: '0', suffixText: kCurrencies.firstWhere((c) => c.code == _currency).symbol),
                validator: (v) =>
                    parseAmount(v ?? '', allowZero: true) == null ? 'اكتب مبلغ صحيح' : null,
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: kGreen,
                  value: _demo,
                  onChanged: (v) => setState(() => _demo = v),
                  title: const Text('تحميل بيانات تجريبية', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('معاملات وأهداف جاهزة عشان تجرب التطبيق. تقدر تمسحها بعدين.',
                      style: TextStyle(color: ac.muted, fontSize: 12)),
                ),
              ),
              const SizedBox(height: 26),
              PrimaryButton(_busy ? '...' : 'ابدأ', onPressed: _busy ? null : _go),
            ],
          ),
        ),
      ),
    );
  }
}
