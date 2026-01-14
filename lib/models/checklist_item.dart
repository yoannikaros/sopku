class ChecklistItem {
  final int? id;
  final int sopId;
  final String title;
  final String description;
  final int orderIndex;

  ChecklistItem({
    this.id,
    required this.sopId,
    required this.title,
    required this.description,
    required this.orderIndex,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sop_id': sopId,
      'title': title,
      'description': description,
      'order_index': orderIndex,
    };
  }

  factory ChecklistItem.fromMap(Map<String, dynamic> map) {
    return ChecklistItem(
      id: map['id'] as int?,
      sopId: map['sop_id'] as int,
      title: map['title'] as String,
      description: map['description'] as String,
      orderIndex: map['order_index'] as int,
    );
  }

  ChecklistItem copyWith({
    int? id,
    int? sopId,
    String? title,
    String? description,
    int? orderIndex,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      sopId: sopId ?? this.sopId,
      title: title ?? this.title,
      description: description ?? this.description,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }
}
