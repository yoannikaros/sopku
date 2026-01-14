class TemplateChecklistItem {
  final int? id;
  final int templateId;
  final String title;
  final String description;
  final int orderIndex;

  TemplateChecklistItem({
    this.id,
    required this.templateId,
    required this.title,
    required this.description,
    required this.orderIndex,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'template_id': templateId,
      'title': title,
      'description': description,
      'order_index': orderIndex,
    };
  }

  factory TemplateChecklistItem.fromMap(Map<String, dynamic> map) {
    return TemplateChecklistItem(
      id: map['id'] as int?,
      templateId: map['template_id'] as int,
      title: map['title'] as String,
      description: map['description'] as String,
      orderIndex: map['order_index'] as int,
    );
  }

  TemplateChecklistItem copyWith({
    int? id,
    int? templateId,
    String? title,
    String? description,
    int? orderIndex,
  }) {
    return TemplateChecklistItem(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      title: title ?? this.title,
      description: description ?? this.description,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }
}
