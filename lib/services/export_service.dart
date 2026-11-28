import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../data/repository.dart';

class ExportRange {
  final String label;
  final String from;
  final String to;
  const ExportRange(this.label, this.from, this.to);

  static List<ExportRange> presets(DateTime now) {
    final t = DateTime(now.year, now.month, now.day);
    return [
      ExportRange('هذا الشهر', isoDate(DateTime(t.year, t.month, 1)),
          isoDate(DateTime(t.year, t.month + 1, 0))),
      ExportRange('آخر 3 شهور', isoDate(DateTime(t.year, t.month - 2, 1)),
          isoDate(DateTime(t.year, t.month + 1, 0))),
      ExportRange('هذه السنة', isoDate(DateTime(t.year, 1, 1)),
          isoDate(DateTime(t.year, 12, 31))),
      const ExportRange('كل البيانات', '0000-01-01', '9999-12-31'),
    ];
  }
}

String _csvCell(String s) {
  var v = s;
  // Neutralise spreadsheet formula injection.
  if (v.isNotEmpty && '=+-@'.contains(v[0]) && double.tryParse(v) == null) {
    v = "'$v";
  }
  if (v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r')) {
    return '"${v.replaceAll('"', '""')}"';
  }
  return v;
}

String buildCsv(List<Txn> txns) {
  final b = StringBuffer('\uFEFF');
  b.writeln('التاريخ,النوع,التصنيف,المبلغ,طريقة الدفع,ملاحظة');
  for (final t in txns) {
    final amt = (t.amount / 100).toStringAsFixed(2);
    b.writeln([
      t.date,
      t.isExpense ? 'مصروف' : 'دخل',
      _csvCell(t.catName),
      amt,
      _csvCell(t.payment),
      _csvCell(t.note),
    ].join(','));
  }
  return b.toString();
}

class PdfFonts {
  final Uint8List regular;
  final Uint8List bold;
  final Uint8List latinRegular;
  final Uint8List latinBold;
  PdfFonts(this.regular, this.bold, this.latinRegular, this.latinBold);

  static Future<PdfFonts> fromAssets() async {
    Future<Uint8List> load(String n) async =>
        (await rootBundle.load('assets/fonts/$n')).buffer.asUint8List();
    return PdfFonts(
      await load('NotoSansArabic-Regular.ttf'),
      await load('NotoSansArabic-Bold.ttf'),
      await load('NotoSans-Regular.ttf'),
      await load('NotoSans-Bold.ttf'),
    );
  }
}

class ReportData {
  final String title;
  final String periodLabel;
  final String symbol;
  final int income;
  final int expense;
  final int budget;
  final List<CategoryTotal> byCategory;
  final List<Txn> txns;
  ReportData({
    required this.title,
    required this.periodLabel,
    required this.symbol,
    required this.income,
    required this.expense,
    required this.budget,
    required this.byCategory,
    required this.txns,
  });
}

Future<ReportData> collectReport(Repository repo, ExportRange r, String symbol) async {
  final from = r.from;
  final to = r.to;
  final income = await repo.total('income', from, to);
  final expense = await repo.total('expense', from, to);
  final cats = await repo.totalsByCategory('expense', from, to);
  final txns = await repo.txns(from: from, to: to);
  final budget = await repo.budgetFor(monthKey(today()));
  return ReportData(
    title: 'تقرير المصاريف',
    periodLabel: r.label,
    symbol: symbol,
    income: income,
    expense: expense,
    budget: budget,
    byCategory: cats.where((c) => c.total > 0).toList()
      ..sort((a, b) => b.total.compareTo(a.total)),
    txns: txns,
  );
}

Future<Uint8List> buildPdf(ReportData d, PdfFonts fonts) async {
  final base = pw.Font.ttf(fonts.regular.buffer.asByteData());
  final bold = pw.Font.ttf(fonts.bold.buffer.asByteData());
  final latin = pw.Font.ttf(fonts.latinRegular.buffer.asByteData());
  final latinBold = pw.Font.ttf(fonts.latinBold.buffer.asByteData());
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(
      base: base,
      bold: bold,
      fontFallback: [latin, latinBold],
    ),
  );
  const green = PdfColor.fromInt(0xFF0E9F6E);
  const grey = PdfColor.fromInt(0xFF6B7780);
  const line = PdfColor.fromInt(0xFFE2E8E5);
  final net = d.income - d.expense;

  pw.Widget cell(String t, {bool header = false, pw.TextAlign align = pw.TextAlign.right, PdfColor? color, bool ltr = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: pw.Text(t,
            textAlign: align,
            textDirection: ltr ? pw.TextDirection.ltr : pw.TextDirection.rtl,
            style: pw.TextStyle(
              fontSize: header ? 10 : 9.5,
              fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color ?? (header ? PdfColors.white : PdfColors.black),
            )),
      );

  pw.Widget stat(String label, String value, PdfColor c) => pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.symmetric(horizontal: 3),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: line),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text(label,
                textDirection: pw.TextDirection.rtl,
                style: const pw.TextStyle(fontSize: 9, color: grey)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                textDirection: pw.TextDirection.ltr,
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: c)),
          ]),
        ),
      );

  // Tables: columns are laid out right-to-left by reversing the cell order.
  pw.Table table(List<String> headers, List<List<String>> rows,
      Map<int, pw.TableColumnWidth> widths,
      {List<PdfColor?> Function(int row)? colors}) {
    List<T> rev<T>(List<T> l) => l.reversed.toList();
    final n = headers.length;
    final rw = {for (var i = 0; i < n; i++) n - 1 - i: widths[i] ?? const pw.FlexColumnWidth()};
    return pw.Table(
      columnWidths: rw,
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: line, width: 0.5),
        bottom: pw.BorderSide(color: line, width: 0.5),
      ),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: green),
          children: rev(headers).map((h) => cell(h, header: true)).toList(),
        ),
        for (var i = 0; i < rows.length; i++)
          pw.TableRow(
            children: rev(List.generate(n, (j) {
              final cs = colors?.call(i);
              return cell(rows[i][j], color: cs == null ? null : cs[j], ltr: RegExp(r'^[-+]?\s*[0-9]').hasMatch(rows[i][j]));
            })),
          ),
      ],
    );
  }

  final catRows = d.byCategory.map((c) {
    final pct = d.expense == 0 ? 0 : c.total / d.expense * 100;
    return [c.category.name, fmtMoney(c.total, d.symbol), '${pct.round()}%'];
  }).toList();

  final txRows = d.txns.map((t) {
    final sign = t.isExpense ? '-' : '+';
    return [
      t.date,
      t.catName,
      t.note.isEmpty ? '-' : t.note,
      t.payment.isEmpty ? '-' : t.payment,
      '$sign ${fmtMoney(t.amount, d.symbol)}',
    ];
  }).toList();

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      textDirection: pw.TextDirection.rtl,
      header: (c) => pw.Container(
        alignment: pw.Alignment.centerRight,
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Text('مصروفي',
            textDirection: pw.TextDirection.rtl,
            style: pw.TextStyle(fontSize: 9, color: grey, fontWeight: pw.FontWeight.bold)),
      ),
      footer: (c) => pw.Container(
        alignment: pw.Alignment.center,
        child: pw.Text('${c.pageNumber} / ${c.pagesCount}',
            textDirection: pw.TextDirection.ltr,
            style: const pw.TextStyle(fontSize: 9, color: grey)),
      ),
      build: (c) => [
        pw.Text(d.title,
            textDirection: pw.TextDirection.rtl,
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: green)),
        pw.SizedBox(height: 4),
        pw.Text('الفترة: ${d.periodLabel}  |  تاريخ التقرير: ${fmtDate(today())}',
            textDirection: pw.TextDirection.rtl,
            style: const pw.TextStyle(fontSize: 10, color: grey)),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            stat('إجمالي المصاريف', fmtMoney(d.expense, d.symbol), PdfColors.red700),
            stat('إجمالي الدخل', fmtMoney(d.income, d.symbol), green),
            stat('الصافي', fmtMoney(net, d.symbol), net < 0 ? PdfColors.red700 : green),
            stat('الميزانية الشهرية', fmtMoney(d.budget, d.symbol), PdfColors.black),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Text('المصاريف حسب التصنيف',
            textDirection: pw.TextDirection.rtl,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        if (catRows.isEmpty)
          pw.Text('لا توجد مصاريف في هذه الفترة',
              textDirection: pw.TextDirection.rtl,
              style: const pw.TextStyle(fontSize: 10, color: grey))
        else
          table(['التصنيف', 'المبلغ', 'النسبة'], catRows, {
            0: const pw.FlexColumnWidth(3),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(1),
          }),
        pw.SizedBox(height: 18),
        pw.Text('المعاملات: ${d.txns.length}',
            textDirection: pw.TextDirection.rtl,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        if (txRows.isEmpty)
          pw.Text('لا توجد معاملات في هذه الفترة',
              textDirection: pw.TextDirection.rtl,
              style: const pw.TextStyle(fontSize: 10, color: grey))
        else
          table(['التاريخ', 'التصنيف', 'ملاحظة', 'طريقة الدفع', 'المبلغ'], txRows, {
            0: const pw.FlexColumnWidth(2),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(3),
            3: const pw.FlexColumnWidth(2.2),
            4: const pw.FlexColumnWidth(2.4),
          }, colors: (i) {
            final e = d.txns[i].isExpense;
            return [null, null, null, null, e ? PdfColors.red700 : green];
          }),
      ],
    ),
  );
  return doc.save();
}

/// Delivers files to the user: save with the system file picker or share.
class FileDelivery {
  static Future<bool> saveAs(String fileName, Uint8List bytes, String mime) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mime,
    );
    return uri != null;
  }

  static Future<void> share(String fileName, Uint8List bytes, String mime) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$fileName');
    await f.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path, mimeType: mime)], subject: fileName),
    );
  }
}

Uint8List utf8Bytes(String s) => Uint8List.fromList(utf8.encode(s));

String stamp(DateTime d) =>
    '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}_${d.hour.toString().padLeft(2, '0')}${d.minute.toString().padLeft(2, '0')}';
