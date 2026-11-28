import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/repository.dart';
import '../services/export_service.dart';
import '../state/scope.dart';
import '../widgets/common.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});
  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  late final List<ExportRange> _ranges;
  int _range = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ranges = ExportRange.presets(DateTime.now());
  }

  Future<void> _deliver(String fileName, Uint8List bytes, String mime, String what) async {
    final mode = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.ac.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text(what, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ListTile(
                leading: const Icon(Icons.save_alt, color: kGreen),
                title: const Text('حفظ في الجهاز'),
                onTap: () => Navigator.pop(c, 'save')),
            ListTile(
                leading: const Icon(Icons.share_outlined, color: kGreen),
                title: const Text('مشاركة'),
                onTap: () => Navigator.pop(c, 'share')),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (mode == null || !mounted) return;
    try {
      if (mode == 'save') {
        final ok = await FileDelivery.saveAs(fileName, bytes, mime);
        if (mounted && ok) toast(context, 'تم حفظ الملف: $fileName');
      } else {
        await FileDelivery.share(fileName, bytes, mime);
      }
    } catch (e) {
      if (mounted) toast(context, 'تعذر إتمام العملية: $e', error: true);
    }
  }

  Future<void> _export(String kind) async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.app;
    final r = _ranges[_range];
    try {
      final s = stamp(DateTime.now());
      if (kind == 'pdf') {
        final data = await collectReport(app.repo, r, app.currencyCode);
        final bytes = await buildPdf(data, await PdfFonts.fromAssets());
        if (!mounted) return;
        await _deliver('masrofi_report_$s.pdf', bytes, 'application/pdf', 'تقرير PDF');
      } else if (kind == 'csv') {
        final txns = await app.repo.txns(from: r.from, to: r.to);
        if (!mounted) return;
        await _deliver('masrofi_transactions_$s.csv', utf8Bytes(buildCsv(txns)), 'text/csv', 'ملف CSV (${txns.length} معاملة)');
      } else {
        final json = await app.repo.exportJson();
        if (!mounted) return;
        await _deliver('masrofi_backup_$s.json', utf8Bytes(json), 'application/json', 'نسخة احتياطية كاملة');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final app = context.app;
    final file = await FilePicker.pickFile(
      type: FileType.any,
      dialogTitle: 'اختر ملف النسخة الاحتياطية (.json)',
    );
    if (file == null || !mounted) return;
    final String text;
    try {
      text = utf8.decode(await file.readAsBytes());
    } catch (_) {
      if (mounted) toast(context, 'تعذر قراءة الملف', error: true);
      return;
    }
    if (!mounted) return;
    final ok = await confirm(context, 'استعادة نسخة احتياطية',
        'هيتم استبدال كل بياناتك الحالية ببيانات الملف (${file.name}). تكمل؟',
        ok: 'استعادة', danger: true);
    if (!ok || !mounted) return;
    try {
      await app.repo.importJson(text);
      await app.load();
      app.changed();
      if (mounted) toast(context, 'تمت استعادة البيانات بنجاح');
    } on ValidationError catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } catch (e) {
      if (mounted) toast(context, 'فشلت الاستعادة: الملف غير صالح', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return Scaffold(
      appBar: simpleAppBar('تصدير ونسخ احتياطي', actions: const [SizedBox(width: 48)]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('تصدير التقارير', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('اختر الفترة ثم نوع الملف', style: TextStyle(fontSize: 12.5, color: ac.muted)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _ranges.length; i++)
                  ChoiceChip(
                    label: Text(_ranges[i].label),
                    selected: _range == i,
                    selectedColor: ac.softGreen,
                    onSelected: (_) => setState(() => _range = i),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _Action(Icons.picture_as_pdf_outlined, 'تقرير PDF', 'ملخص + التصنيفات + كل المعاملات', () => _export('pdf')),
            const SizedBox(height: 8),
            _Action(Icons.table_chart_outlined, 'ملف CSV', 'يفتح في Excel أو Google Sheets', () => _export('csv')),
            const SizedBox(height: 24),
            const Text('النسخ الاحتياطي', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('نسخة كاملة بكل بياناتك (JSON)، تقدر تستعيدها في أي وقت', style: TextStyle(fontSize: 12.5, color: ac.muted)),
            const SizedBox(height: 10),
            _Action(Icons.cloud_download_outlined, 'إنشاء نسخة احتياطية', 'تحفظ كل المعاملات والتصنيفات والأهداف', () => _export('json')),
            const SizedBox(height: 8),
            _Action(Icons.settings_backup_restore, 'استعادة نسخة احتياطية', 'يستبدل البيانات الحالية', _restore),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Center(child: CircularProgressIndicator(color: kGreen)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;
  const _Action(this.icon, this.title, this.sub, this.onTap);
  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: ac.softGreen, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: kGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                Text(sub, style: TextStyle(fontSize: 12, color: ac.muted)),
              ],
            ),
          ),
          Icon(Icons.chevron_left, color: ac.muted),
        ],
      ),
    );
  }
}
