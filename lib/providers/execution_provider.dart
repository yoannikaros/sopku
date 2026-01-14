import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/checklist_execution.dart';
import '../models/execution_item.dart';
import '../utils/constants.dart';

class ExecutionProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<ChecklistExecution> _executions = [];
  Map<int, List<ExecutionItem>> _executionItems = {};
  ChecklistExecution? _currentExecution;
  bool _isLoading = false;

  List<ChecklistExecution> get executions => _executions;
  ChecklistExecution? get currentExecution => _currentExecution;
  bool get isLoading => _isLoading;

  List<ExecutionItem> getItemsForExecution(int executionId) {
    return _executionItems[executionId] ?? [];
  }

  double getProgress(int executionId) {
    final items = _executionItems[executionId] ?? [];
    if (items.isEmpty) return 0.0;
    final checkedCount = items.where((i) => i.isChecked).length;
    return checkedCount / items.length;
  }

  Future<void> loadExecutions({int? sopId}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await _dbHelper.query(
        'checklist_executions',
        where: sopId != null ? 'sop_id = ?' : null,
        whereArgs: sopId != null ? [sopId] : null,
        orderBy: 'started_at DESC',
      );
      _executions = data.map((e) => ChecklistExecution.fromMap(e)).toList();
    } catch (e) {
      debugPrint('Error loading executions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadExecutionItems(int executionId) async {
    try {
      final data = await _dbHelper.query(
        'execution_items',
        where: 'execution_id = ?',
        whereArgs: [executionId],
      );
      _executionItems[executionId] = data
          .map((e) => ExecutionItem.fromMap(e))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading execution items: $e');
    }
  }

  Future<int> startExecution(int sopId, List<int> checklistItemIds) async {
    try {
      final execution = ChecklistExecution(
        sopId: sopId,
        status: ExecutionStatus.inProgress,
      );

      final executionId = await _dbHelper.insert(
        'checklist_executions',
        execution.toMap(),
      );
      _currentExecution = execution.copyWith(id: executionId);

      // Create execution items
      final items = <ExecutionItem>[];
      for (var itemId in checklistItemIds) {
        final executionItem = ExecutionItem(
          executionId: executionId,
          itemId: itemId,
        );
        final id = await _dbHelper.insert(
          'execution_items',
          executionItem.toMap(),
        );
        items.add(executionItem.copyWith(id: id));
      }

      _executionItems[executionId] = items;
      _executions.insert(0, _currentExecution!);
      notifyListeners();

      return executionId;
    } catch (e) {
      debugPrint('Error starting execution: $e');
      rethrow;
    }
  }

  Future<void> toggleItemCheck(
    int executionId,
    int itemId,
    bool isChecked, {
    String? notes,
  }) async {
    try {
      final items = _executionItems[executionId];
      if (items == null) return;

      final index = items.indexWhere((i) => i.itemId == itemId);
      if (index == -1) return;

      final updatedItem = items[index].copyWith(
        isChecked: isChecked,
        checkedAt: isChecked ? DateTime.now() : null,
        notes: notes ?? items[index].notes,
      );

      await _dbHelper.update('execution_items', updatedItem.toMap(), 'id = ?', [
        updatedItem.id,
      ]);

      items[index] = updatedItem;
      notifyListeners();
    } catch (e) {
      debugPrint('Error toggling item check: $e');
      rethrow;
    }
  }

  Future<void> completeExecution(int executionId, {String? notes}) async {
    try {
      final execution = _executions.firstWhere((e) => e.id == executionId);
      final updatedExecution = execution.copyWith(
        status: ExecutionStatus.completed,
        completedAt: DateTime.now(),
        notes: notes ?? execution.notes,
      );

      await _dbHelper.update(
        'checklist_executions',
        updatedExecution.toMap(),
        'id = ?',
        [executionId],
      );

      final index = _executions.indexWhere((e) => e.id == executionId);
      if (index != -1) {
        _executions[index] = updatedExecution;
      }

      if (_currentExecution?.id == executionId) {
        _currentExecution = null;
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error completing execution: $e');
      rethrow;
    }
  }

  Future<void> cancelExecution(int executionId) async {
    try {
      final execution = _executions.firstWhere((e) => e.id == executionId);
      final updatedExecution = execution.copyWith(
        status: ExecutionStatus.cancelled,
        completedAt: DateTime.now(),
      );

      await _dbHelper.update(
        'checklist_executions',
        updatedExecution.toMap(),
        'id = ?',
        [executionId],
      );

      final index = _executions.indexWhere((e) => e.id == executionId);
      if (index != -1) {
        _executions[index] = updatedExecution;
      }

      if (_currentExecution?.id == executionId) {
        _currentExecution = null;
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error cancelling execution: $e');
      rethrow;
    }
  }

  void setCurrentExecution(ChecklistExecution? execution) {
    _currentExecution = execution;
    notifyListeners();
  }
}
