import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/template.dart';
import '../models/bill.dart';
import '../utils/number_to_words.dart';
import 'classic_invoice_layout.dart';

class PdfGenerator {
  static PdfColor _hexToColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return PdfColor.fromInt(int.parse(hex, radix: 16));
  }

  static PdfAssets? _assets;

  static Future<PdfAssets> _loadAssets() async {
    if (_assets != null) return _assets!;
    Future<pw.Font> font(String name) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$name'));
    _assets = PdfAssets(
      serifBold: await font('BookmanOldStyle-Bold.ttf'),
      sans: await font('CenturyGothic.ttf'),
      sansBold: await font('CenturyGothic-Bold.ttf'),
      signature: pw.MemoryImage(
          (await rootBundle.load('assets/images/signature.png')).buffer.asUint8List()),
    );
    return _assets!;
  }

  static Future<Uint8List> buildPdfBytes(BillTemplate template, Bill bill) async {
    if (template.layout == 'classic_invoice') {
      final doc = pw.Document();
      ClassicInvoiceLayout(template, bill, await _loadAssets()).addTo(doc);
      return doc.save();
    }
    return _buildGenericPdf(template, bill);
  }

  /// Saves under `Bills/year/MM-Month/Party/` using the day the bill was
  /// actually made, even if the printed invoice date was changed.
  static Future<File> generateBillPdf(BillTemplate template, Bill bill) async {
    final bytes = await buildPdfBytes(template, bill);
    final dir = await getApplicationDocumentsDirectory();
    final made = bill.createdAt;
    final party = (bill.partyName.isNotEmpty ? bill.partyName : 'General')
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final partyDir =
        '${dir.path}/Bills/${DateFormat('yyyy').format(made)}/${DateFormat('MM-MMMM').format(made)}/$party';
    await Directory(partyDir).create(recursive: true);
    final file = File(
        '$partyDir/${DateFormat('yyyy-MM-dd').format(made)}_Bill-${bill.billNumber.toString().padLeft(4, '0')}.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  static Future<Uint8List> _buildGenericPdf(BillTemplate template, Bill bill) async {
    await _loadSignatureImage();
    final pdf = pw.Document();
    final primaryColor = _hexToColor(template.style.primaryColor);
    final headerBg = _hexToColor(template.style.headerBgColor);
    final borderColor = _hexToColor(template.style.tableBorderColor);
    final fontSize = template.style.fontSize;

    final headerStyle = pw.TextStyle(
      fontSize: fontSize + 6,
      fontWeight: pw.FontWeight.bold,
      color: primaryColor,
    );
    final normalStyle = pw.TextStyle(fontSize: fontSize);
    final smallStyle = pw.TextStyle(fontSize: fontSize - 1);
    final boldStyle = pw.TextStyle(
        fontSize: fontSize, fontWeight: pw.FontWeight.bold);
    final smallBoldStyle = pw.TextStyle(
        fontSize: fontSize - 1, fontWeight: pw.FontWeight.bold);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader(template, headerStyle, normalStyle, smallStyle,
                  primaryColor, headerBg),
              pw.SizedBox(height: 4),
              _buildBillTypeBar(template, primaryColor),
              pw.SizedBox(height: 6),
              _buildMetaAndParty(template, bill, normalStyle, smallStyle,
                  boldStyle, borderColor),
              pw.SizedBox(height: 6),
              _buildItemTable(template, bill, normalStyle, smallBoldStyle,
                  boldStyle, borderColor, fontSize),
              pw.SizedBox(height: 6),
              if (template.footer.showTaxSummary)
                _buildTaxSummary(bill, normalStyle, boldStyle, borderColor),
              if (template.footer.showAmountInWords)
                _buildAmountInWords(
                    template.footer.showTaxSummary
                        ? _totalWithTax(bill)
                        : bill.totalAmount,
                    smallStyle),
              if (template.footer.showTerms && template.footer.terms.isNotEmpty)
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: _buildTerms(template.footer.terms, smallStyle),
                    ),
                    if (template.footer.showSignature)
                      pw.Expanded(
                        flex: 2,
                        child: _buildSignature(template, normalStyle),
                      ),
                  ],
                ),
              if (!template.footer.showTerms && template.footer.showSignature)
                _buildSignature(template, normalStyle),
              if (template.footer.showTerms || template.footer.showSignature)
                pw.SizedBox(height: 0)
              else
                pw.Spacer(),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildHeader(
    BillTemplate template,
    pw.TextStyle headerStyle,
    pw.TextStyle normalStyle,
    pw.TextStyle smallStyle,
    PdfColor primaryColor,
    PdfColor headerBg,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: headerBg,
        border: pw.Border.all(color: primaryColor, width: 1.5),
      ),
      child: pw.Column(
        children: [
          pw.Text(template.header.businessName, style: headerStyle),
          if (template.header.tagline != null)
            pw.Text(template.header.tagline!, style: smallStyle),
          pw.SizedBox(height: 4),
          if (template.header.address != null)
            pw.Text(template.header.address!,
                style: smallStyle, textAlign: pw.TextAlign.center),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              if (template.header.phone != null)
                pw.Text('Ph: ${template.header.phone!}  ', style: smallStyle),
              if (template.header.email != null)
                pw.Text('Email: ${template.header.email!}  ',
                    style: smallStyle),
              if (template.header.website != null)
                pw.Text('Web: ${template.header.website!}', style: smallStyle),
            ],
          ),
          if (template.header.gstin != null)
            pw.Text('GSTIN: ${template.header.gstin!}',
                style: pw.TextStyle(
                    fontSize: normalStyle.fontSize,
                    fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  static pw.Widget _buildBillTypeBar(
      BillTemplate template, PdfColor primaryColor) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      decoration: pw.BoxDecoration(
        color: primaryColor,
      ),
      child: pw.Text(
        template.billType.toUpperCase(),
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _buildMetaAndParty(
    BillTemplate template,
    Bill bill,
    pw.TextStyle normalStyle,
    pw.TextStyle smallStyle,
    pw.TextStyle boldStyle,
    PdfColor borderColor,
  ) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 0.5),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Container(
              padding: const pw.EdgeInsets.all(6),
              decoration: pw.BoxDecoration(
                border: pw.Border(
                    right: pw.BorderSide(color: borderColor, width: 0.5)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final f in template.partyFields)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: pw.RichText(
                        text: pw.TextSpan(
                          children: [
                            pw.TextSpan(text: '${f.label}: ', style: boldStyle),
                            pw.TextSpan(
                                text: bill.partyValues[f.id] ?? '',
                                style: normalStyle),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Container(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final f in template.metaFields)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: pw.RichText(
                        text: pw.TextSpan(
                          children: [
                            pw.TextSpan(text: '${f.label}: ', style: boldStyle),
                            pw.TextSpan(
                                text: bill.metaValues[f.id] ?? '',
                                style: normalStyle),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildItemTable(
    BillTemplate template,
    Bill bill,
    pw.TextStyle normalStyle,
    pw.TextStyle smallBoldStyle,
    pw.TextStyle boldStyle,
    PdfColor borderColor,
    double fontSize,
  ) {
    final visibleCols =
        template.columns.where((c) => c.id != 'sr').toList();
    final hasSr = template.columns.any((c) => c.id == 'sr');

    return pw.Table(
      border: pw.TableBorder.all(color: borderColor, width: 0.5),
      columnWidths: {
        if (hasSr) 0: const pw.FixedColumnWidth(30),
        for (int i = 0; i < visibleCols.length; i++)
          i + (hasSr ? 1 : 0): pw.FlexColumnWidth(visibleCols[i].width),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('e0e0e0'),
          ),
          children: [
            if (hasSr)
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text('Sr', style: smallBoldStyle,
                    textAlign: pw.TextAlign.center),
              ),
            for (final col in visibleCols)
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(col.label, style: smallBoldStyle,
                    textAlign: pw.TextAlign.center),
              ),
          ],
        ),
        for (int i = 0; i < bill.items.length; i++)
          pw.TableRow(
            children: [
              if (hasSr)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text('${i + 1}', style: normalStyle,
                      textAlign: pw.TextAlign.center),
                ),
              for (final col in visibleCols)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(
                    _formatValue(bill.items[i].values[col.id], col.type),
                    style: normalStyle,
                    textAlign: _colAlign(col),
                  ),
                ),
            ],
          ),
        if (template.footer.showTotal)
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('f5f5f5'),
            ),
            children: [
              if (hasSr)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text('', style: boldStyle),
                ),
              for (int i = 0; i < visibleCols.length; i++)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(
                    i == 0
                        ? 'TOTAL'
                        : (i == visibleCols.length - 1
                            ? _formatNumber(bill.totalAmount)
                            : ''),
                    style: boldStyle,
                    textAlign: i == 0
                        ? pw.TextAlign.left
                        : pw.TextAlign.right,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  static double _totalWithTax(Bill bill) {
    final beforeTax = bill.totalAmount;
    final cgst = beforeTax * bill.cgstPercent / 100;
    final sgst = beforeTax * bill.sgstPercent / 100;
    final igst = beforeTax * bill.igstPercent / 100;
    return beforeTax + cgst + sgst + igst;
  }

  static pw.Widget _buildTaxSummary(
    Bill bill,
    pw.TextStyle normalStyle,
    pw.TextStyle boldStyle,
    PdfColor borderColor,
  ) {
    final beforeTax = bill.totalAmount;
    final cgst = beforeTax * bill.cgstPercent / 100;
    final sgst = beforeTax * bill.sgstPercent / 100;
    final igst = beforeTax * bill.igstPercent / 100;
    final totalTax = cgst + sgst + igst;
    final afterTax = beforeTax + totalTax;

    pw.Widget row(String label, double value, {bool bold = false}) {
      final style = bold ? boldStyle : normalStyle;
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: borderColor, width: 0.3)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.SizedBox(width: 200, child: pw.Text(label, style: style, textAlign: pw.TextAlign.right)),
            pw.SizedBox(width: 10),
            pw.SizedBox(width: 100, child: pw.Text(_formatNumber(value), style: style, textAlign: pw.TextAlign.right)),
          ],
        ),
      );
    }

    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 320,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: borderColor, width: 0.5),
        ),
        child: pw.Column(
          children: [
            row('Total Amount Before Tax', beforeTax),
            if (bill.cgstPercent > 0) row('Add : CGST @ ${bill.cgstPercent}%', cgst),
            if (bill.sgstPercent > 0) row('Add : SGST @ ${bill.sgstPercent}%', sgst),
            if (bill.igstPercent > 0) row('Add : IGST @ ${bill.igstPercent}%', igst),
            if (totalTax > 0) row('TOTAL TAX AMOUNT', totalTax),
            row('TOTAL AMOUNT AFTER TAX', afterTax, bold: true),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildAmountInWords(
      double amount, pw.TextStyle smallStyle) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      child: pw.Text(
        'Amount in words: ${NumberToWords.convert(amount)}',
        style: pw.TextStyle(
            fontSize: smallStyle.fontSize, fontStyle: pw.FontStyle.italic),
      ),
    );
  }

  static pw.Widget _buildTerms(List<String> terms, pw.TextStyle smallStyle) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Terms & Conditions:',
              style: pw.TextStyle(
                  fontSize: smallStyle.fontSize,
                  fontWeight: pw.FontWeight.bold)),
          for (final t in terms)
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: 8, top: 2),
              child: pw.Text('• $t', style: smallStyle),
            ),
        ],
      ),
    );
  }

  static pw.MemoryImage? _signatureImage;

  static Future<void> _loadSignatureImage() async {
    _signatureImage ??= (await _loadAssets()).signature;
  }

  static pw.Widget _buildSignature(
      BillTemplate template, pw.TextStyle normalStyle) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text('Receiver\'s Signature', style: normalStyle),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (_signatureImage != null)
              pw.Image(_signatureImage!, width: 80, height: 40)
            else
              pw.SizedBox(height: 40),
            pw.Text('For ${template.header.businessName}', style: normalStyle),
            pw.Text('Proprietor',
                style: pw.TextStyle(fontSize: normalStyle.fontSize! - 1)),
          ],
        ),
      ],
    );
  }

  static String _formatValue(dynamic value, String type) {
    if (value == null) return '';
    if (value is num) return _formatNumber(value.toDouble());
    return value.toString();
  }

  static pw.TextAlign _colAlign(TemplateColumn col) {
    if (col.type == 'text' || col.type == 'multiline') return pw.TextAlign.left;
    return pw.TextAlign.right;
  }

  static String _formatNumber(double n) {
    if (n == n.truncate()) return NumberFormat('#,##,###', 'en_IN').format(n.truncate());
    return NumberFormat('#,##,###.##', 'en_IN').format(n);
  }
}
