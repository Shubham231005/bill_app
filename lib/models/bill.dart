class Bill {
  final String id;
  String templateId;
  int billNumber;
  DateTime date;
  Map<String, String> metaValues;
  String partyName;
  Map<String, String> partyValues;
  List<BillItem> items;
  double totalAmount;
  double cgstPercent;
  double sgstPercent;
  double igstPercent;
  bool isDelivered;
  bool isPaid;
  String? pdfPath;
  DateTime createdAt;
  DateTime updatedAt;

  Bill({
    required this.id,
    required this.templateId,
    required this.billNumber,
    required this.date,
    this.metaValues = const {},
    this.partyName = '',
    this.partyValues = const {},
    this.items = const [],
    this.totalAmount = 0,
    this.cgstPercent = 0,
    this.sgstPercent = 0,
    this.igstPercent = 0,
    this.isDelivered = false,
    this.isPaid = false,
    this.pdfPath,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'billNumber': billNumber,
        'date': date.toIso8601String(),
        'metaValues': metaValues,
        'partyName': partyName,
        'partyValues': partyValues,
        'items': items.map((i) => i.toJson()).toList(),
        'totalAmount': totalAmount,
        'cgstPercent': cgstPercent,
        'sgstPercent': sgstPercent,
        'igstPercent': igstPercent,
        'isDelivered': isDelivered,
        'isPaid': isPaid,
        'pdfPath': pdfPath,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
        id: json['id'],
        templateId: json['templateId'],
        billNumber: json['billNumber'],
        date: DateTime.parse(json['date']),
        metaValues: Map<String, String>.from(json['metaValues'] ?? {}),
        partyName: json['partyName'] ?? '',
        partyValues: Map<String, String>.from(json['partyValues'] ?? {}),
        items: (json['items'] as List?)
                ?.map((i) => BillItem.fromJson(i))
                .toList() ??
            [],
        totalAmount: (json['totalAmount'] ?? 0).toDouble(),
        cgstPercent: (json['cgstPercent'] ?? 0).toDouble(),
        sgstPercent: (json['sgstPercent'] ?? 0).toDouble(),
        igstPercent: (json['igstPercent'] ?? 0).toDouble(),
        isDelivered: json['isDelivered'] ?? false,
        isPaid: json['isPaid'] ?? false,
        pdfPath: json['pdfPath'],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'])
            : null,
      );
}

class BillItem {
  Map<String, dynamic> values;

  BillItem({Map<String, dynamic>? values}) : values = values ?? {};

  Map<String, dynamic> toJson() => values;

  factory BillItem.fromJson(Map<String, dynamic> json) =>
      BillItem(values: Map<String, dynamic>.from(json));
}
