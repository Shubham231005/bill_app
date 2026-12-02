class BillTemplate {
  final String id;
  String name;
  String billType;
  String layout; // generic, classic_invoice
  TemplateHeader header;
  List<MetaField> metaFields;
  List<PartyField> partyFields;
  List<TemplateColumn> columns;
  TemplateFooter footer;
  TemplateStyle style;
  int nextBillNumber;

  BillTemplate({
    required this.id,
    required this.name,
    this.billType = 'Delivery Challan',
    this.layout = 'generic',
    required this.header,
    required this.metaFields,
    required this.partyFields,
    required this.columns,
    required this.footer,
    TemplateStyle? style,
    this.nextBillNumber = 1,
  }) : style = style ?? TemplateStyle();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'billType': billType,
        'layout': layout,
        'header': header.toJson(),
        'metaFields': metaFields.map((f) => f.toJson()).toList(),
        'partyFields': partyFields.map((f) => f.toJson()).toList(),
        'columns': columns.map((c) => c.toJson()).toList(),
        'footer': footer.toJson(),
        'style': style.toJson(),
        'nextBillNumber': nextBillNumber,
      };

  factory BillTemplate.fromJson(Map<String, dynamic> json) => BillTemplate(
        id: json['id'],
        name: json['name'],
        billType: json['billType'] ?? 'Delivery Challan',
        layout: json['layout'] ?? 'generic',
        header: TemplateHeader.fromJson(json['header']),
        metaFields:
            (json['metaFields'] as List).map((f) => MetaField.fromJson(f)).toList(),
        partyFields:
            (json['partyFields'] as List).map((f) => PartyField.fromJson(f)).toList(),
        columns:
            (json['columns'] as List).map((c) => TemplateColumn.fromJson(c)).toList(),
        footer: TemplateFooter.fromJson(json['footer']),
        style: json['style'] != null
            ? TemplateStyle.fromJson(json['style'])
            : TemplateStyle(),
        nextBillNumber: json['nextBillNumber'] ?? 1,
      );
}

class TemplateHeader {
  String businessName;
  String? tagline;
  String? address;
  String? gstin;
  String? phone;
  String? email;
  String? website;
  String? logoPath;

  TemplateHeader({
    required this.businessName,
    this.tagline,
    this.address,
    this.gstin,
    this.phone,
    this.email,
    this.website,
    this.logoPath,
  });

  Map<String, dynamic> toJson() => {
        'businessName': businessName,
        'tagline': tagline,
        'address': address,
        'gstin': gstin,
        'phone': phone,
        'email': email,
        'website': website,
        'logoPath': logoPath,
      };

  factory TemplateHeader.fromJson(Map<String, dynamic> json) => TemplateHeader(
        businessName: json['businessName'],
        tagline: json['tagline'],
        address: json['address'],
        gstin: json['gstin'],
        phone: json['phone'],
        email: json['email'],
        website: json['website'],
        logoPath: json['logoPath'],
      );
}

class MetaField {
  final String id;
  String label;
  String type; // text, date, auto_number

  MetaField({required this.id, required this.label, this.type = 'text'});

  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'type': type};

  factory MetaField.fromJson(Map<String, dynamic> json) => MetaField(
        id: json['id'],
        label: json['label'],
        type: json['type'] ?? 'text',
      );
}

class PartyField {
  final String id;
  String label;

  PartyField({required this.id, required this.label});

  Map<String, dynamic> toJson() => {'id': id, 'label': label};

  factory PartyField.fromJson(Map<String, dynamic> json) =>
      PartyField(id: json['id'], label: json['label']);
}

class TemplateColumn {
  final String id;
  String label;
  String type; // text, number, formula
  String? formula;
  String? group;
  double width;

  TemplateColumn({
    required this.id,
    required this.label,
    this.type = 'text',
    this.formula,
    this.group,
    this.width = 1.0,
  });

  bool get isFormula => formula != null && formula!.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'type': type,
        if (formula != null) 'formula': formula,
        if (group != null) 'group': group,
        'width': width,
      };

  factory TemplateColumn.fromJson(Map<String, dynamic> json) => TemplateColumn(
        id: json['id'],
        label: json['label'],
        type: json['formula'] != null ? 'formula' : (json['type'] ?? 'text'),
        formula: json['formula'],
        group: json['group'],
        width: (json['width'] ?? 1.0).toDouble(),
      );
}

class TemplateFooter {
  bool showTotal;
  bool showAmountInWords;
  bool showSignature;
  bool showTerms;
  List<String> terms;
  bool showTaxSummary;
  Map<String, String> bankDetails;

  TemplateFooter({
    this.showTotal = true,
    this.showAmountInWords = false,
    this.showSignature = true,
    this.showTerms = false,
    this.terms = const [],
    this.showTaxSummary = false,
    this.bankDetails = const {},
  });

  Map<String, dynamic> toJson() => {
        'showTotal': showTotal,
        'showAmountInWords': showAmountInWords,
        'showSignature': showSignature,
        'showTerms': showTerms,
        'terms': terms,
        'showTaxSummary': showTaxSummary,
        'bankDetails': bankDetails,
      };

  factory TemplateFooter.fromJson(Map<String, dynamic> json) => TemplateFooter(
        showTotal: json['showTotal'] ?? true,
        showAmountInWords: json['showAmountInWords'] ?? false,
        showSignature: json['showSignature'] ?? true,
        showTerms: json['showTerms'] ?? false,
        terms: (json['terms'] as List?)?.cast<String>() ?? [],
        showTaxSummary: json['showTaxSummary'] ?? false,
        bankDetails: Map<String, String>.from(json['bankDetails'] ?? {}),
      );
}

class TemplateStyle {
  String primaryColor;
  String headerBgColor;
  String tableBorderColor;
  double fontSize;

  TemplateStyle({
    this.primaryColor = '#1a237e',
    this.headerBgColor = '#e8eaf6',
    this.tableBorderColor = '#000000',
    this.fontSize = 10,
  });

  Map<String, dynamic> toJson() => {
        'primaryColor': primaryColor,
        'headerBgColor': headerBgColor,
        'tableBorderColor': tableBorderColor,
        'fontSize': fontSize,
      };

  factory TemplateStyle.fromJson(Map<String, dynamic> json) => TemplateStyle(
        primaryColor: json['primaryColor'] ?? '#1a237e',
        headerBgColor: json['headerBgColor'] ?? '#e8eaf6',
        tableBorderColor: json['tableBorderColor'] ?? '#000000',
        fontSize: (json['fontSize'] ?? 10).toDouble(),
      );
}
