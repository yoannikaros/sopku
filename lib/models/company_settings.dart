class CompanySettings {
  final int? id;
  final String companyName;
  final DateTime updatedAt;

  CompanySettings({this.id, required this.companyName, DateTime? updatedAt})
    : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'company_name': companyName,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory CompanySettings.fromMap(Map<String, dynamic> map) {
    return CompanySettings(
      id: map['id'] as int?,
      companyName: map['company_name'] as String,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  CompanySettings copyWith({
    int? id,
    String? companyName,
    DateTime? updatedAt,
  }) {
    return CompanySettings(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
