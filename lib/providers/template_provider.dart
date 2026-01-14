import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/sop_template.dart';
import '../models/template_checklist_item.dart';

class TemplateProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<SopTemplate> _templates = [];
  Map<int, List<TemplateChecklistItem>> _templateItems = {};
  bool _isLoading = false;

  List<SopTemplate> get templates => _templates;
  bool get isLoading => _isLoading;

  List<TemplateChecklistItem> getItemsForTemplate(int templateId) {
    return _templateItems[templateId] ?? [];
  }

  Future<void> loadTemplates() async {
    _isLoading = true;
    notifyListeners();

    try {
      final maps = await _dbHelper.queryAll('sop_templates');
      _templates = maps.map((map) => SopTemplate.fromMap(map)).toList();
      _templates.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('Error loading templates: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTemplateItems(int templateId) async {
    try {
      final maps = await _dbHelper.query(
        'template_checklist_items',
        where: 'template_id = ?',
        whereArgs: [templateId],
        orderBy: 'order_index ASC',
      );
      _templateItems[templateId] = maps
          .map((map) => TemplateChecklistItem.fromMap(map))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading template items: $e');
    }
  }

  Future<int?> createTemplate({
    required String name,
    required String description,
    required int categoryId,
    required List<Map<String, String>> checklistItems,
  }) async {
    try {
      final template = SopTemplate(
        name: name,
        description: description,
        categoryId: categoryId,
        createdAt: DateTime.now(),
      );

      final templateId = await _dbHelper.insert(
        'sop_templates',
        template.toMap(),
      );

      // Insert checklist items
      for (int i = 0; i < checklistItems.length; i++) {
        final item = TemplateChecklistItem(
          templateId: templateId,
          title: checklistItems[i]['title']!,
          description: checklistItems[i]['description']!,
          orderIndex: i,
        );
        await _dbHelper.insert('template_checklist_items', item.toMap());
      }

      await loadTemplates();
      return templateId;
    } catch (e) {
      debugPrint('Error creating template: $e');
      return null;
    }
  }

  Future<void> deleteTemplate(int id) async {
    try {
      await _dbHelper.delete('sop_templates', 'id = ?', [id]);
      await loadTemplates();
    } catch (e) {
      debugPrint('Error deleting template: $e');
    }
  }

  SopTemplate? getTemplateById(int id) {
    try {
      return _templates.firstWhere((template) => template.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<int?> saveAsTemplate({
    required int sopId,
    required String name,
    required String description,
    required int categoryId,
    required List<Map<String, dynamic>> checklistItems,
  }) async {
    try {
      final template = SopTemplate(
        name: name,
        description: description,
        categoryId: categoryId,
        createdAt: DateTime.now(),
      );

      final templateId = await _dbHelper.insert(
        'sop_templates',
        template.toMap(),
      );

      // Insert checklist items
      for (int i = 0; i < checklistItems.length; i++) {
        final item = TemplateChecklistItem(
          templateId: templateId,
          title: checklistItems[i]['title'] as String,
          description: checklistItems[i]['description'] as String,
          orderIndex: i,
        );
        await _dbHelper.insert('template_checklist_items', item.toMap());
      }

      await loadTemplates();
      return templateId;
    } catch (e) {
      debugPrint('Error saving SOP as template: $e');
      return null;
    }
  }
}
