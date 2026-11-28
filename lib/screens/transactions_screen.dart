import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../state/scope.dart';
import '../widgets/common.dart';
import 'add_transaction_screen.dart';
import 'home_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _type; // null = all
  Timer? _debounce;
  final Set<int> _hidden = {};

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = v);
    });
  }

  Future<void> _delete(Txn t) async {
    final app = context.app;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hidden.add(t.id));
    await app.repo.deleteTxn(t.id);
    app.changed();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('تم حذف المعاملة'),
      action: SnackBarAction(
        label: 'تراجع',
        textColor: kGreen,
        onPressed: () async {
          await app.repo.restoreTxn(t);
          if (mounted) setState(() => _hidden.remove(t.id));
          app.changed();
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ac = context.ac;
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Text('المعاملات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _search,
            onChanged: _onSearch,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'ابحث عن معاملة...',
              prefixIcon: Icon(Icons.search, color: ac.muted),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: ac.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ac.border),
            ),
            child: Row(
              children: [
                _Tab('الكل', _type == null, () => setState(() => _type = null)),
                _Tab('المصاريف', _type == 'expense', () => setState(() => _type = 'expense')),
                _Tab('الدخل', _type == 'income', () => setState(() => _type = 'income')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: LiveQuery<List<Txn>>(
            key: ValueKey('$_type|$_query'),
            app: app,
            query: () => app.repo.txns(type: _type, query: _query),
            builder: (context, all) {
              final list = all.where((t) => !_hidden.contains(t.id)).toList();
              if (list.isEmpty) {
                return EmptyState(
                  icon: _query.isNotEmpty ? Icons.search_off : Icons.receipt_long_outlined,
                  title: _query.isNotEmpty ? 'مفيش نتائج للبحث' : 'لا توجد معاملات',
                  subtitle: _query.isNotEmpty ? 'جرب كلمة تانية' : 'اضغط + لإضافة معاملة جديدة',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                itemCount: list.length,
                itemBuilder: (c, i) {
                  final t = list[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Dismissible(
                      key: ValueKey('tx${t.id}'),
                      direction: DismissDirection.horizontal,
                      background: _swipeBg(Alignment.centerRight),
                      secondaryBackground: _swipeBg(Alignment.centerLeft),
                      onDismissed: (_) => _delete(t),
                      child: AppCard(
                        padding: EdgeInsets.zero,
                        child: TxnTile(
                          txn: t,
                          app: app,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => AddTransactionScreen(type: t.type, edit: t))),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _swipeBg(Alignment a) => Container(
        alignment: a,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      );
}

class _Tab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Tab(this.label, this.active, this.onTap);
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? kGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : context.ac.muted)),
        ),
      ),
    );
  }
}
