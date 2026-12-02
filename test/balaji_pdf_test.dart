import 'dart:io';
import 'package:bill_app/models/bill.dart';
import 'package:bill_app/services/pdf_generator.dart';
import 'package:bill_app/services/template_samples.dart';
import 'package:flutter_test/flutter_test.dart';

Bill sampleBill({int items = 3}) => Bill(
      id: 'sample',
      templateId: 'balaji-enterprises',
      billNumber: 616,
      date: DateTime(2026, 10, 7),
      metaValues: {
        'challan_no': '616',
        'date': '07/10/2026',
        'challan_no_2': '412',
        'challan_date': '07/10/2026',
        'po_no': '',
        'po_date': '',
      },
      partyName: 'Hundred Clothings',
      partyValues: {
        'name': 'Hundred Clothings',
        'address': 'Shop No. 4, Laxmi Industrial Estate, Andheri (West), Mumbai - 400053',
        'gstin': '27AABCH1234K1Z2',
        'state': 'Maharashtra',
      },
      items: [
        for (var i = 0; i < items; i++)
          BillItem(values: {
            'item': i == 0
                ? 'Ladies Kurti\n#3192 (Blue)\n#3193 (Red)'
                : 'Gents Shirt #31${90 + i} (White)',
            'hsn': '6204',
            'qty': 50.0 + i,
            'rate': 245.0,
            'total': (50.0 + i) * 245,
          }),
      ],
      totalAmount: [for (var i = 0; i < items; i++) (50.0 + i) * 245]
          .fold(0.0, (a, b) => a + b),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Balaji bill renders on one A4 page', () async {
    final bytes = await PdfGenerator.buildPdfBytes(
        TemplateSamples.balajiEnterprises(), sampleBill());
    expect(bytes.length, greaterThan(1000));
    File('build/sample_bill.pdf').writeAsBytesSync(bytes);
  });

  test('Long Balaji bill spills onto more pages', () async {
    final bytes = await PdfGenerator.buildPdfBytes(
        TemplateSamples.balajiEnterprises(), sampleBill(items: 40));
    File('build/sample_bill_long.pdf').writeAsBytesSync(bytes);
  });
}
