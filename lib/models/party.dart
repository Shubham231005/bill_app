class Party {
  final String id;
  String name;
  String? address;
  String? gstin;
  String? pan;
  String? phone;
  String? stateCode;
  String? placeOfSupply;
  DateTime createdAt;

  Party({
    required this.id,
    required this.name,
    this.address,
    this.gstin,
    this.pan,
    this.phone,
    this.stateCode,
    this.placeOfSupply,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'gstin': gstin,
        'pan': pan,
        'phone': phone,
        'stateCode': stateCode,
        'placeOfSupply': placeOfSupply,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Party.fromJson(Map<String, dynamic> json) => Party(
        id: json['id'],
        name: json['name'],
        address: json['address'],
        gstin: json['gstin'],
        pan: json['pan'],
        phone: json['phone'],
        stateCode: json['stateCode'],
        placeOfSupply: json['placeOfSupply'],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : null,
      );
}
