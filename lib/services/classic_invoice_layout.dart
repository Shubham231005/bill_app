import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/bill.dart';
import '../models/template.dart';
import '../utils/number_to_words.dart';

class PdfAssets {
  final pw.Font serifBold;
  final pw.Font sans;
  final pw.Font sansBold;
  final pw.MemoryImage? signature;

  PdfAssets({
    required this.serifBold,
    required this.sans,
    required this.sansBold,
    this.signature,
  });
}

/// Replicates a printed Indian "Tax Invoice" billbook page on A4.
/// Section heights are scaled from the Balaji Enterprises billbook.
class ClassicInvoiceLayout {
  static const _margin = 22.0;
  static const _border = 0.9;
  static const _headerH = 76.0;
  static const _addressH = 34.0;
  static const _metaRowH = 21.0;
  static const _tableHeadH = 26.0;
  static const _footRowH = 19.0;
  static const _termsH = 94.0;
  static const _itemFont = 9.5;
  static const _ink = PdfColor.fromInt(0xFF0D2A6B);

  final BillTemplate t;
  final Bill b;
  final PdfAssets a;

  late final double _w;
  late final List<double> _colW;
  late final double _bodyH;

  ClassicInvoiceLayout(this.t, this.b, this.a) {
    final format = PdfPageFormat.a4;
    _w = format.width - 2 * _margin;
    final totalFlex = t.columns.fold<double>(0, (s, c) => s + c.width);
    _colW = [for (final c in t.columns) c.width / totalFlex * _w];
    final fixed = _headerH +
        _addressH +
        _metaRowH * t.metaFields.length +
        _tableHeadH +
        _footRowH * 6 +
        _termsH;
    _bodyH = format.height - 2 * _margin - fixed;
  }

  void addTo(pw.Document doc) {
    final pages = _paginate();
    for (var p = 0; p < pages.length; p++) {
      final isLast = p == pages.length - 1;
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(_margin),
        theme: pw.ThemeData.withFont(base: a.sans, bold: a.sansBold),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(border: pw.Border.all(width: _border)),
          child: pw.Column(children: [
            _header(),
            _address(),
            _partyAndMeta(),
            _tableHead(),
            _tableBody(pages[p].first, pages[p].last),
            _footer(isLast),
            _terms(),
          ]),
        ),
      ));
    }
  }

  // ---------- pagination ----------

  int get _amountCol => t.columns.length - 1;

  int get _itemCol => t.columns.indexWhere((c) => c.type == 'multiline');

  double _rowHeight(BillItem item) {
    var lines = 1;
    if (_itemCol >= 0) {
      final text = item.values[t.columns[_itemCol].id]?.toString() ?? '';
      final charsPerLine =
          ((_colW[_itemCol] - 8) / (_itemFont * 0.56)).floor().clamp(10, 200);
      lines = text
          .split('\n')
          .map((l) => (l.length / charsPerLine).ceil().clamp(1, 99))
          .fold(0, (s, n) => s + n);
    }
    return lines * _itemFont * 1.25 + 5;
  }

  /// Returns [start, end) item index ranges, one per page.
  List<List<int>> _paginate() {
    final pages = <List<int>>[];
    var start = 0;
    var used = 0.0;
    for (var i = 0; i < b.items.length; i++) {
      final h = _rowHeight(b.items[i]);
      if (used + h > _bodyH - 8 && i > start) {
        pages.add([start, i]);
        start = i;
        used = 0;
      }
      used += h;
    }
    pages.add([start, b.items.length]);
    return pages;
  }

  // ---------- text helpers ----------

  pw.TextStyle _s(double size, {bool bold = false, PdfColor? color}) =>
      pw.TextStyle(
        font: bold ? a.sansBold : a.sans,
        fontSize: size,
        color: color ?? PdfColors.black,
      );

  pw.TextStyle _value([double size = 10]) => _s(size, bold: true, color: _ink);

  pw.Widget _underlined(String value, {double size = 10}) => pw.Container(
        padding: const pw.EdgeInsets.only(left: 4, bottom: 1),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(width: 0.6)),
        ),
        child: pw.Text(value.isEmpty ? ' ' : value,
            style: _value(size), maxLines: 1, overflow: pw.TextOverflow.clip),
      );

  static const _topLine =
      pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(width: _border)));

  // ---------- sections ----------

  pw.Widget _header() {
    final h = t.header;
    final phones = (h.phone ?? '')
        .split(RegExp(r'\s*[/,]\s*'))
        .where((p) => p.isNotEmpty)
        .toList();

    return pw.SizedBox(
      height: _headerH,
      child: pw.Stack(fit: pw.StackFit.expand, children: [
        pw.Align(
          alignment: pw.Alignment.topCenter,
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(top: 5, left: 40),
            child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
              pw.Text(t.billType.toUpperCase(),
                  style: _s(9, bold: true).copyWith(
                      decoration: pw.TextDecoration.underline,
                      decorationThickness: 1.2)),
              pw.SizedBox(height: 1),
              pw.Text(h.businessName,
                  style: pw.TextStyle(font: a.serifBold, fontSize: 28)),
              pw.SizedBox(height: 2),
              if (h.tagline != null)
                pw.Text(h.tagline!, style: _s(9.5, bold: true)),
            ]),
          ),
        ),
        pw.Positioned(left: 14, top: 8, child: _logo()),
        if (phones.isNotEmpty)
          pw.Positioned(
            right: 6,
            top: 6,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Mob.: ${phones.first}', style: _s(7)),
                for (final p in phones.skip(1)) pw.Text(p, style: _s(7)),
              ],
            ),
          ),
      ]),
    );
  }

  /// "BE" monogram with the two swooshes from the printed billbook.
  pw.Widget _logo() {
    final initials = t.header.businessName
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0])
        .toList();
    const swooshes = '''
<svg viewBox="0 0 100 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M1,50 C0,16 40,-4 84,7 C44,0 10,18 1,50 Z" fill="#000"/>
  <path d="M84,22 C100,34 100,60 82,74 C93,58 93,38 84,22 Z" fill="#000"/>
</svg>''';
    return pw.SizedBox(
      width: 78,
      height: 60,
      child: pw.Stack(children: [
        pw.SvgImage(svg: swooshes, width: 78, height: 60),
        if (initials.isNotEmpty)
          pw.Positioned(
            left: 9,
            top: 6,
            child: pw.Text(initials[0],
                style: pw.TextStyle(font: a.serifBold, fontSize: 40)),
          ),
        if (initials.length > 1)
          pw.Positioned(
            left: 36,
            top: 19,
            child: pw.Text(initials[1],
                style: pw.TextStyle(font: a.serifBold, fontSize: 31)),
          ),
      ]),
    );
  }

  pw.Widget _address() {
    final h = t.header;
    return pw.Container(
      height: _addressH,
      decoration: _topLine,
      alignment: pw.Alignment.center,
      child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
        if (h.address != null) pw.Text(h.address!, style: _s(10)),
        if (h.email != null) pw.Text('E-mail id : ${h.email}', style: _s(10)),
      ]),
    );
  }

  pw.Widget _partyAndMeta() {
    final height = _metaRowH * t.metaFields.length;
    final leftW = _w * 0.615;
    final pv = b.partyValues;
    final addressLines = _wrap(pv['address'] ?? '', 52, 3);
    final rowH = (height - 6) / 5;

    pw.Widget line(List<pw.Widget> children) => pw.SizedBox(
          height: rowH,
          child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: children),
        );
    pw.Widget label(String text) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2, right: 4),
          child: pw.Text(text, style: _s(9.5)),
        );

    final left = pw.Padding(
      padding: const pw.EdgeInsets.fromLTRB(8, 0, 10, 6),
      child: pw.Column(children: [
        line([label('M/s.'), pw.Expanded(child: _underlined(pv['name'] ?? '', size: 10.5))]),
        line([label('Add.:'), pw.Expanded(child: _underlined(addressLines[0]))]),
        line([pw.Expanded(child: _underlined(addressLines[1]))]),
        line([pw.Expanded(child: _underlined(addressLines[2]))]),
        line([
          label('GSTIN :'),
          pw.Expanded(flex: 3, child: _underlined(pv['gstin'] ?? '')),
          pw.SizedBox(width: 6),
          label('State'),
          pw.Expanded(flex: 2, child: _underlined(pv['state'] ?? '')),
        ]),
      ]),
    );

    final meta = t.metaFields;
    final right = pw.Column(children: [
      for (var i = 0; i < meta.length; i++)
        pw.Container(
          height: _metaRowH,
          padding: const pw.EdgeInsets.only(left: 8, right: 6),
          decoration: i < meta.length - 1
              ? const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(width: 0.7)))
              : null,
          child: pw.Row(children: [
            pw.SizedBox(width: 82, child: pw.Text(meta[i].label, style: _s(9))),
            pw.Expanded(
              child: pw.Text(b.metaValues[meta[i].id] ?? '',
                  style: _value(10.5), maxLines: 1),
            ),
          ]),
        ),
    ]);

    return pw.Container(
      height: height,
      decoration: _topLine,
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.SizedBox(width: leftW, child: left),
        pw.Expanded(
          child: pw.Container(
            decoration: const pw.BoxDecoration(
                border: pw.Border(left: pw.BorderSide(width: _border))),
            child: right,
          ),
        ),
      ]),
    );
  }

  pw.BoxDecoration _colDivider(int i) => pw.BoxDecoration(
        border: i < t.columns.length - 1
            ? const pw.Border(right: pw.BorderSide(width: 0.8))
            : null,
      );

  pw.Widget _tableHead() {
    return pw.Container(
      height: _tableHeadH,
      decoration: _topLine,
      child: pw.Row(children: [
        for (var i = 0; i < t.columns.length; i++)
          pw.Container(
            width: _colW[i],
            decoration: _colDivider(i),
            alignment: pw.Alignment.center,
            child: pw.Text(t.columns[i].label,
                style: _s(i == 0 ? 8.5 : 9.5, bold: true),
                textAlign: pw.TextAlign.center),
          ),
      ]),
    );
  }

  pw.Widget _tableBody(int start, int end) {
    return pw.Container(
      height: _bodyH,
      decoration: _topLine,
      child: pw.Stack(fit: pw.StackFit.expand, children: [
        pw.Row(children: [
          for (var i = 0; i < t.columns.length; i++)
            pw.Container(width: _colW[i], decoration: _colDivider(i)),
        ]),
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (var r = start; r < end; r++) _itemRow(r),
            ],
          ),
        ),
      ]),
    );
  }

  pw.Widget _itemRow(int index) {
    final item = b.items[index];
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < t.columns.length; i++)
            pw.Container(
              width: _colW[i],
              padding: const pw.EdgeInsets.symmetric(horizontal: 5),
              child: pw.Text(
                _cell(t.columns[i], item, index),
                style: _value(_itemFont),
                textAlign: _align(t.columns[i], i),
              ),
            ),
        ],
      ),
    );
  }

  String _cell(TemplateColumn col, BillItem item, int index) {
    if (col.id == 'sr') return '${index + 1}';
    final v = item.values[col.id];
    if (v == null) return '';
    if (v is num) {
      if (v == 0 && col.isFormula == false) return '';
      return col.id == t.columns[_amountCol].id ? _money(v.toDouble()) : _num(v.toDouble());
    }
    return v.toString();
  }

  pw.TextAlign _align(TemplateColumn col, int i) {
    if (col.id == 'sr' || col.id == 'hsn') return pw.TextAlign.center;
    if (col.type == 'text' || col.type == 'multiline') return pw.TextAlign.left;
    return pw.TextAlign.right;
  }

  pw.Widget _footer(bool isLast) {
    final leftW = _colW.sublist(0, _amountCol - 2).fold<double>(0, (s, w) => s + w);
    final labelW = _colW[_amountCol - 2] + _colW[_amountCol - 1];

    final before = b.totalAmount;
    final cgst = before * b.cgstPercent / 100;
    final sgst = before * b.sgstPercent / 100;
    final igst = before * b.igstPercent / 100;
    final tax = cgst + sgst + igst;
    final after = before + tax;

    String pct(String name, double p) =>
        p > 0 ? 'Add : $name @ ${_num(p)}%' : 'Add : $name';
    String amt(double v) => isLast && v > 0 ? _money(v) : '';

    final rows = <List<String>>[
      ['Total Amount Before Tax', isLast ? _money(before) : ''],
      [pct('CGST', b.cgstPercent), amt(cgst)],
      [pct('SGST', b.sgstPercent), amt(sgst)],
      [pct('IGST', b.igstPercent), amt(igst)],
      ['TOTAL TAX AMOUNT', amt(tax)],
      ['TOTAL AMOUNT AFTER TAX', isLast ? _money(after) : ''],
    ];

    final words = isLast ? NumberToWords.convert(after) : 'Continued on next page...';
    final wordLines = _wrap(words, 58, 2);

    final left = pw.Column(children: [
      pw.Container(
        height: _footRowH * 2,
        padding: const pw.EdgeInsets.fromLTRB(6, 0, 10, 4),
        child: pw.Column(children: [
          pw.Expanded(
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 2, right: 4),
                child: pw.Text('Amount In Words', style: _s(9)),
              ),
              pw.Expanded(child: _underlined(wordLines[0], size: 8.5)),
            ]),
          ),
          pw.Expanded(
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Expanded(child: _underlined(wordLines[1], size: 8.5)),
            ]),
          ),
        ]),
      ),
      pw.Expanded(
        child: pw.Container(
          decoration: _topLine,
          padding: const pw.EdgeInsets.fromLTRB(10, 4, 6, 4),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            children: [
              for (final e in t.footer.bankDetails.entries)
                pw.Row(children: [
                  pw.SizedBox(width: 76, child: pw.Text(e.key, style: _s(9))),
                  pw.SizedBox(width: 14, child: pw.Text(':', style: _s(9))),
                  pw.SizedBox(width: 30),
                  pw.Text(e.value, style: _s(9, bold: true)),
                ]),
            ],
          ),
        ),
      ),
    ]);

    final right = pw.Column(children: [
      for (var i = 0; i < rows.length; i++)
        pw.Container(
          height: _footRowH,
          decoration: i < rows.length - 1
              ? const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(width: 0.8)))
              : null,
          child: pw.Row(children: [
            pw.Container(
              width: labelW,
              alignment: pw.Alignment.centerRight,
              padding: const pw.EdgeInsets.only(right: 4),
              decoration: const pw.BoxDecoration(
                  border: pw.Border(right: pw.BorderSide(width: 0.8))),
              child: pw.Text(rows[i][0], style: _s(7, bold: true)),
            ),
            pw.Expanded(
              child: pw.Container(
                alignment: pw.Alignment.centerRight,
                padding: const pw.EdgeInsets.only(right: 5),
                child: pw.Text(rows[i][1],
                    style: _value(i == rows.length - 1 ? 10 : 9.5)),
              ),
            ),
          ]),
        ),
    ]);

    return pw.Container(
      height: _footRowH * 6,
      decoration: _topLine,
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.SizedBox(width: leftW, child: left),
        pw.Expanded(
          child: pw.Container(
            decoration: const pw.BoxDecoration(
                border: pw.Border(left: pw.BorderSide(width: _border))),
            child: right,
          ),
        ),
      ]),
    );
  }

  pw.Widget _terms() {
    final leftW = _colW.sublist(0, _amountCol - 2).fold<double>(0, (s, w) => s + w);
    final terms = t.footer.terms;

    final left = pw.Padding(
      padding: const pw.EdgeInsets.fromLTRB(8, 5, 6, 4),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Terms & Conditions :', style: _s(9.5, bold: true)),
          pw.SizedBox(height: 2),
          for (var i = 0; i < terms.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 1),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(width: 12, child: pw.Text('${i + 1})', style: _s(7.5))),
                  pw.Expanded(child: pw.Text(terms[i], style: _s(7.5))),
                ],
              ),
            ),
        ],
      ),
    );

    final right = pw.Padding(
      padding: const pw.EdgeInsets.fromLTRB(6, 4, 6, 5),
      child: pw.Column(children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('For ', style: _s(9)),
            pw.Text(t.header.businessName,
                style: pw.TextStyle(font: a.serifBold, fontSize: 12.5)),
          ],
        ),
        pw.Expanded(
          child: pw.Align(
            alignment: pw.Alignment.bottomRight,
            child: a.signature != null && t.footer.showSignature
                ? pw.Padding(
                    padding: const pw.EdgeInsets.only(right: 8),
                    child: pw.Image(a.signature!, height: 40),
                  )
                : pw.SizedBox(),
          ),
        ),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Receivers Sign.', style: _s(8, bold: true)),
            pw.Text('Proprietor', style: _s(8, bold: true)),
          ],
        ),
      ]),
    );

    return pw.Container(
      height: _termsH,
      decoration: _topLine,
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.SizedBox(width: leftW, child: left),
        pw.Expanded(
          child: pw.Container(
            decoration: const pw.BoxDecoration(
                border: pw.Border(left: pw.BorderSide(width: _border))),
            child: right,
          ),
        ),
      ]),
    );
  }

  // ---------- formatting ----------

  static List<String> _wrap(String text, int maxChars, int maxLines) {
    final lines = <String>[];
    for (final para in text.split('\n')) {
      var current = '';
      for (final word in para.split(' ')) {
        if (current.isEmpty) {
          current = word;
        } else if (current.length + 1 + word.length <= maxChars) {
          current = '$current $word';
        } else {
          lines.add(current);
          current = word;
        }
      }
      if (current.isNotEmpty) lines.add(current);
    }
    if (lines.length > maxLines) {
      lines[maxLines - 1] = lines.sublist(maxLines - 1).join(' ');
      lines.removeRange(maxLines, lines.length);
    }
    while (lines.length < maxLines) {
      lines.add('');
    }
    return lines;
  }

  static String _num(double v) => v == v.truncateToDouble()
      ? NumberFormat('#,##,##0', 'en_IN').format(v)
      : NumberFormat('#,##,##0.##', 'en_IN').format(v);

  static String _money(double v) => NumberFormat('#,##,##0.00', 'en_IN').format(v);
}
