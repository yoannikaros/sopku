import '../utils/constants.dart';

class ChecklistExecution {
  final int? id;
  final int sopId;
  final DateTime startedAt;
  final DateTime? completedAt;
  final ExecutionStatus status;
  final String notes;

  ChecklistExecution({
    this.id,
    required this.sopId,
    DateTime? startedAt,
    this.completedAt,
    required this.status,
    this.notes = '',
  }) : startedAt = startedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sop_id': sopId,
      'started_at': startedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'status': status.name,
      'notes': notes,
    };
  }

  factory ChecklistExecution.fromMap(Map<String, dynamic> map) {
    return ChecklistExecution(
      id: map['id'] as int?,
      sopId: map['sop_id'] as int,
      startedAt: DateTime.parse(map['started_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      status: ExecutionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => ExecutionStatus.inProgress,
      ),
      notes: map['notes'] as String? ?? '',
    );
  }

  ChecklistExecution copyWith({
    int? id,
    int? sopId,
    DateTime? startedAt,
    DateTime? completedAt,
    ExecutionStatus? status,
    String? notes,
  }) {
    return ChecklistExecution(
      id: id ?? this.id,
      sopId: sopId ?? this.sopId,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }
}
