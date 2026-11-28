import 'package:flutter/material.dart';

import '../core/icons.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

/// Re-runs [query] whenever [app] notifies, and rebuilds with the result.
class LiveQuery<T> extends StatefulWidget {
  final AppState app;
  final Future<T> Function() query;
  final Widget Function(BuildContext, T) builder;
  const LiveQuery({
    super.key,
    required this.app,
    required this.query,
    required this.builder,
  });

  @override
  State<LiveQuery<T>> createState() => _LiveQueryState<T>();
}

class _LiveQueryState<T> extends State<LiveQuery<T>> {
  T? _data;
  bool _has = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    widget.app.addListener(_reload);
    _reload();
  }

  @override
  void didUpdateWidget(covariant LiveQuery<T> old) {
    super.didUpdateWidget(old);
    if (old.app != widget.app) {
      old.app.removeListener(_reload);
      widget.app.addListener(_reload);
    }
    _reload();
  }

  @override
  void dispose() {
    widget.app.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final g = ++_gen;
    final d = await widget.query();
    if (!mounted || g != _gen) return;
    setState(() {
      _data = d;
      _has = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_has) {
      return const Center(child: CircularProgressIndicator(color: kGreen));
    }
    return widget.builder(context, _data as T);
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.onTap,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return Material(
      color: color ?? ac.card,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: ac.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  final String icon;
  final int color;
  final double size;
  const CategoryAvatar({
    super.key,
    required this.icon,
    required this.color,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(iconFor(icon), color: c, size: size * 0.5),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.text, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!,
                style: const TextStyle(
                    color: kGreen, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: ac.softGreen, shape: BoxShape.circle),
              child: Icon(icon, color: kGreen, size: 34),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ac.muted, fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(text,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
      );
}

void toast(BuildContext context, String msg, {bool error = false, SnackBarAction? action}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(fontFamily: kFont)),
    backgroundColor: error ? kRed : const Color(0xFF1F2D28),
    action: action,
  ));
}

Future<bool> confirm(BuildContext context, String title, String body,
    {String ok = 'تأكيد', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok, style: TextStyle(color: danger ? kRed : kGreen, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return r ?? false;
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  const PrimaryButton(this.text, {super.key, this.onPressed, this.icon});
  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
            Text(text),
          ],
        ),
      );
}

class AppBarBack extends StatelessWidget {
  const AppBarBack({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.chevron_right, size: 28),
        onPressed: () => Navigator.maybePop(context),
      );
}

PreferredSizeWidget simpleAppBar(String title, {List<Widget>? actions}) => AppBar(
      title: Text(title),
      leading: const AppBarBack(),
      actions: actions,
    );
