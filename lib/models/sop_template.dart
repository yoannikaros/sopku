class SopTemplate {
  final int? id;
  final String name;
  final String description;
  final int categoryId;
  final DateTime createdAt;

  SopTemplate({
    this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category_id': categoryId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SopTemplate.fromMap(Map<String, dynamic> map) {
    return SopTemplate(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String,
      categoryId: map['category_id'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  SopTemplate copyWith({
    int? id,
    String? name,
    String? description,
    int? categoryId,
    DateTime? createdAt,
  }) {
    return SopTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
