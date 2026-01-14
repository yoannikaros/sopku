class ExecutionItem {
  final int? id;
  final int executionId;
  final int itemId;
  final bool isChecked;
  final DateTime? checkedAt;
  final String notes;

  ExecutionItem({
    this.id,
    required this.executionId,
    required this.itemId,
    this.isChecked = false,
    this.checkedAt,
    this.notes = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'execution_id': executionId,
      'item_id': itemId,
      'is_checked': isChecked ? 1 : 0,
      'checked_at': checkedAt?.toIso8601String(),
      'notes': notes,
    };
  }

  factory ExecutionItem.fromMap(Map<String, dynamic> map) {
    return ExecutionItem(
      id: map['id'] as int?,
      executionId: map['execution_id'] as int,
      itemId: map['item_id'] as int,
      isChecked: (map['is_checked'] as int) == 1,
      checkedAt: map['checked_at'] != null
          ? DateTime.parse(map['checked_at'] as String)
          : null,
      notes: map['notes'] as String? ?? '',
    );
  }

  ExecutionItem copyWith({
    int? id,
    int? executionId,
    int? itemId,
    bool? isChecked,
    DateTime? checkedAt,
    String? notes,
  }) {
    return ExecutionItem(
      id: id ?? this.id,
      executionId: executionId ?? this.executionId,
      itemId: itemId ?? this.itemId,
      isChecked: isChecked ?? this.isChecked,
      checkedAt: checkedAt ?? this.checkedAt,
      notes: notes ?? this.notes,
    );
  }
}
