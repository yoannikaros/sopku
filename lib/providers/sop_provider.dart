import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/sop.dart';

class SopProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Sop> _sops = [];
  bool _isLoading = false;
  String _searchQuery = '';
  int? _selectedCategoryId;

  List<Sop> get sops {
    var filtered = _sops;

    if (_selectedCategoryId != null) {
      filtered = filtered
          .where((s) => s.categoryId == _selectedCategoryId)
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (s) =>
                s.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                s.description.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ),
          )
          .toList();
    }

    return filtered;
  }

  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  Future<void> loadSops() async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await _dbHelper.query('sops', orderBy: 'updated_at DESC');
      _sops = data.map((e) => Sop.fromMap(e)).toList();
    } catch (e) {
      debugPrint('Error loading SOPs: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addSop(Sop sop) async {
    try {
      final id = await _dbHelper.insert('sops', sop.toMap());
      _sops.insert(0, sop.copyWith(id: id));
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding SOP: $e');
      rethrow;
    }
  }

  Future<void> updateSop(Sop sop) async {
    try {
      final updatedSop = sop.copyWith(updatedAt: DateTime.now());
      await _dbHelper.update('sops', updatedSop.toMap(), 'id = ?', [sop.id]);
      final index = _sops.indexWhere((s) => s.id == sop.id);
      if (index != -1) {
        _sops[index] = updatedSop;
        // Move to top
        _sops.removeAt(index);
        _sops.insert(0, updatedSop);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating SOP: $e');
      rethrow;
    }
  }

  Future<void> deleteSop(int id) async {
    try {
      await _dbHelper.delete('sops', 'id = ?', [id]);
      _sops.removeWhere((s) => s.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting SOP: $e');
      rethrow;
    }
  }

  Sop? getSopById(int id) {
    try {
      return _sops.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  List<Sop> getSopsByCategory(int categoryId) {
    return _sops.where((s) => s.categoryId == categoryId).toList();
  }
}
