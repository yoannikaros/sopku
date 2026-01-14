import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/checklist_item.dart';

class ChecklistProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  Map<int, List<ChecklistItem>> _itemsBySop = {};
  bool _isLoading = false;

  List<ChecklistItem> getItemsForSop(int sopId) {
    return _itemsBySop[sopId] ?? [];
  }

  bool get isLoading => _isLoading;

  Future<void> loadItemsForSop(int sopId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await _dbHelper.query(
        'checklist_items',
        where: 'sop_id = ?',
        whereArgs: [sopId],
        orderBy: 'order_index ASC',
      );
      _itemsBySop[sopId] = data.map((e) => ChecklistItem.fromMap(e)).toList();
    } catch (e) {
      debugPrint('Error loading checklist items: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addItem(ChecklistItem item) async {
    try {
      final id = await _dbHelper.insert('checklist_items', item.toMap());
      final newItem = item.copyWith(id: id);

      if (_itemsBySop[item.sopId] == null) {
        _itemsBySop[item.sopId] = [];
      }
      _itemsBySop[item.sopId]!.add(newItem);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding checklist item: $e');
      rethrow;
    }
  }

  Future<void> updateItem(ChecklistItem item) async {
    try {
      await _dbHelper.update('checklist_items', item.toMap(), 'id = ?', [
        item.id,
      ]);

      final items = _itemsBySop[item.sopId];
      if (items != null) {
        final index = items.indexWhere((i) => i.id == item.id);
        if (index != -1) {
          items[index] = item;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error updating checklist item: $e');
      rethrow;
    }
  }

  Future<void> deleteItem(int id, int sopId) async {
    try {
      await _dbHelper.delete('checklist_items', 'id = ?', [id]);
      _itemsBySop[sopId]?.removeWhere((i) => i.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting checklist item: $e');
      rethrow;
    }
  }

  Future<void> reorderItems(int sopId, List<ChecklistItem> items) async {
    try {
      for (int i = 0; i < items.length; i++) {
        final updatedItem = items[i].copyWith(orderIndex: i);
        await _dbHelper.update(
          'checklist_items',
          updatedItem.toMap(),
          'id = ?',
          [updatedItem.id],
        );
        items[i] = updatedItem;
      }
      _itemsBySop[sopId] = items;
      notifyListeners();
    } catch (e) {
      debugPrint('Error reordering items: $e');
      rethrow;
    }
  }

  Future<void> deleteAllItemsForSop(int sopId) async {
    try {
      await _dbHelper.delete('checklist_items', 'sop_id = ?', [sopId]);
      _itemsBySop.remove(sopId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting all items for SOP: $e');
      rethrow;
    }
  }
}
