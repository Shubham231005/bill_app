import '../models/template.dart';

class TemplateSamples {
  static BillTemplate balajiEnterprises() => BillTemplate(
        id: 'balaji-enterprises',
        name: 'Balaji Enterprises',
        billType: 'Tax Invoice',
        layout: 'classic_invoice',
        header: TemplateHeader(
          businessName: 'BALAJI ENTERPRISES',
          tagline: 'Mfgre. of : READYMADE GARMENTS',
          address:
              'Gala No. 1/2, Patil Compound, Behind GM Studio, Sakinaka, Andheri (East), Mumbai - 72.',
          gstin: '27ANCPP1311L1Z4',
          phone: '9082006584 / 8850183202',
          email: 'sumanparande21@gmail.com',
        ),
        metaFields: [
          MetaField(id: 'challan_no', label: 'Invoice No.', type: 'auto_number'),
          MetaField(id: 'date', label: 'Invoice Date', type: 'date'),
          MetaField(id: 'challan_no_2', label: 'Challan No.'),
          MetaField(id: 'challan_date', label: 'Challan Date', type: 'date'),
          MetaField(id: 'po_no', label: 'P.O NO.'),
          MetaField(id: 'po_date', label: 'P.O. Date'),
        ],
        partyFields: [
          PartyField(id: 'name', label: 'M/s'),
          PartyField(id: 'address', label: 'Add.'),
          PartyField(id: 'gstin', label: 'GSTIN'),
          PartyField(id: 'state', label: 'State'),
        ],
        // Widths are measured off the printed billbook.
        columns: [
          TemplateColumn(id: 'sr', label: 'Sr.\nNo.', type: 'number', width: 27),
          TemplateColumn(
              id: 'item', label: 'Particulars', type: 'multiline', width: 272),
          TemplateColumn(id: 'hsn', label: 'HSN Code', type: 'text', width: 64),
          TemplateColumn(id: 'qty', label: 'Qty.', type: 'number', width: 62),
          TemplateColumn(id: 'rate', label: 'Rate', type: 'number', width: 64),
          TemplateColumn(
              id: 'total', label: 'Amount', formula: 'qty*rate', width: 66),
        ],
        footer: TemplateFooter(
          showTotal: true,
          showAmountInWords: true,
          showSignature: true,
          showTerms: true,
          showTaxSummary: false,
          terms: [
            "Payments requested by crossed PAYEE'S A/c Cheque / NEFT / RTGS Only",
            'Our responsibility ceases on delivery of the goods in transport',
            'Goods Supplied to order will not be accepted back',
            'Subject to Mumbai jurisdiction',
            'Interest @ 24% p.a. will be charged on bills remaining unpaid one week after due date',
          ],
          bankDetails: {
            'Bank Details': 'BALAJI ENTERPRISES',
            'Bank Name': '',
            'A/c No.': '',
            'IFSC Code': '',
            'Branch': '',
            'GSTIN NO.': '27ANCPP1311L1Z4',
          },
        ),
        style: TemplateStyle(
          primaryColor: '#1a1a1a',
          headerBgColor: '#ffffff',
          tableBorderColor: '#000000',
          fontSize: 9,
        ),
      );


  static BillTemplate kaminiTextile() => BillTemplate(
        id: 'kamini-textile',
        name: 'Kamini Textile',
        billType: 'Delivery Challan',
        header: TemplateHeader(
          businessName: 'KAMINI TEXTILE',
          tagline: 'Manufacturer & Wholesaler of All Types of Fabrics',
          address:
              'Shop No. 12, Textile Market, Ring Road, Surat - 395002, Gujarat',
          gstin: '24ABCDE1234F1Z5',
          phone: '9876543210',
        ),
        metaFields: [
          MetaField(id: 'challan_no', label: 'Challan No.', type: 'auto_number'),
          MetaField(id: 'date', label: 'Date', type: 'date'),
          MetaField(id: 'gr_no', label: 'G.R. No.'),
          MetaField(id: 'vehicle', label: 'Vehicle No.'),
          MetaField(id: 'transport', label: 'Transport'),
        ],
        partyFields: [
          PartyField(id: 'name', label: 'M/s'),
          PartyField(id: 'address', label: 'Address'),
          PartyField(id: 'gstin', label: 'GSTIN'),
          PartyField(id: 'state', label: 'State'),
          PartyField(id: 'state_code', label: 'State Code'),
        ],
        columns: [
          TemplateColumn(id: 'sr', label: 'Sr', type: 'number', width: 0.5),
          TemplateColumn(id: 'style', label: 'STYLE NO.', type: 'text', width: 2),
          TemplateColumn(
              id: 's', label: 'S', type: 'number', group: 'sizes', width: 0.8),
          TemplateColumn(
              id: 'm', label: 'M', type: 'number', group: 'sizes', width: 0.8),
          TemplateColumn(
              id: 'l', label: 'L', type: 'number', group: 'sizes', width: 0.8),
          TemplateColumn(
              id: 'xl', label: 'XL', type: 'number', group: 'sizes', width: 0.8),
          TemplateColumn(
              id: 'xxl', label: 'XXL', type: 'number', group: 'sizes', width: 0.8),
          TemplateColumn(
              id: 'qty', label: 'QTY.', formula: 's+m+l+xl+xxl', width: 1),
          TemplateColumn(id: 'rate', label: 'RATE', type: 'number', width: 1),
          TemplateColumn(
              id: 'total', label: 'TOTAL', formula: 'qty*rate', width: 1.2),
        ],
        footer: TemplateFooter(
          showTotal: true,
          showAmountInWords: true,
          showSignature: true,
        ),
        style: TemplateStyle(
          primaryColor: '#1a237e',
          headerBgColor: '#e8eaf6',
          tableBorderColor: '#333333',
          fontSize: 9,
        ),
      );

  static BillTemplate gujaratFreightTools() => BillTemplate(
        id: 'gujarat-freight-tools',
        name: 'Gujarat Freight Tools',
        billType: 'Tax Invoice',
        header: TemplateHeader(
          businessName: 'GUJARAT FREIGHT TOOLS',
          tagline: 'Manufacturer & Supplier of Industrial Tools',
          address: 'Plot No. 45, GIDC Industrial Area, Rajkot - 360003, Gujarat',
          gstin: '24XYZAB5678C1D2',
          phone: '9988776655',
          email: 'info@gujaratfreight.com',
          website: 'www.gujaratfreight.com',
        ),
        metaFields: [
          MetaField(id: 'challan_no', label: 'Invoice No.', type: 'auto_number'),
          MetaField(id: 'date', label: 'Date', type: 'date'),
          MetaField(id: 'lr_no', label: 'L.R. No.'),
          MetaField(id: 'eway_no', label: 'E-Way Bill No.'),
          MetaField(id: 'transport', label: 'Transport'),
          MetaField(id: 'vehicle', label: 'Vehicle No.'),
        ],
        partyFields: [
          PartyField(id: 'name', label: 'M/S'),
          PartyField(id: 'address', label: 'Address'),
          PartyField(id: 'phone', label: 'Phone'),
          PartyField(id: 'gstin', label: 'GSTIN'),
          PartyField(id: 'place_of_supply', label: 'Place of Supply'),
        ],
        columns: [
          TemplateColumn(id: 'sr', label: 'Sr', type: 'number', width: 0.5),
          TemplateColumn(
              id: 'item', label: 'ITEM DESCRIPTION', type: 'text', width: 3),
          TemplateColumn(id: 'hsn', label: 'HSN', type: 'text', width: 1),
          TemplateColumn(id: 'qty', label: 'QTY', type: 'number', width: 0.8),
          TemplateColumn(id: 'rate', label: 'RATE', type: 'number', width: 1),
          TemplateColumn(
              id: 'taxable', label: 'TAXABLE', formula: 'qty*rate', width: 1.2),
          TemplateColumn(
              id: 'cgst_pct', label: 'CGST%', type: 'number', width: 0.7),
          TemplateColumn(
              id: 'cgst_amt',
              label: 'CGST Amt',
              formula: 'taxable*cgst_pct/100',
              width: 1),
          TemplateColumn(
              id: 'sgst_pct', label: 'SGST%', type: 'number', width: 0.7),
          TemplateColumn(
              id: 'sgst_amt',
              label: 'SGST Amt',
              formula: 'taxable*sgst_pct/100',
              width: 1),
          TemplateColumn(
              id: 'total',
              label: 'TOTAL',
              formula: 'taxable+cgst_amt+sgst_amt',
              width: 1.2),
        ],
        footer: TemplateFooter(
          showTotal: true,
          showAmountInWords: true,
          showSignature: true,
          showTerms: true,
          showTaxSummary: true,
          terms: [
            'Goods once sold will not be taken back.',
            'Interest @ 18% p.a. will be charged on overdue payments.',
            'Subject to Rajkot jurisdiction.',
          ],
        ),
        style: TemplateStyle(
          primaryColor: '#b71c1c',
          headerBgColor: '#ffebee',
          tableBorderColor: '#333333',
          fontSize: 8,
        ),
      );
}
