import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/sop_reminder.dart';

class ReminderProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<SopReminder> _reminders = [];
  bool _isLoading = false;

  List<SopReminder> get reminders => _reminders;
  bool get isLoading => _isLoading;

  List<SopReminder> getRemindersForSop(int sopId) {
    return _reminders.where((r) => r.sopId == sopId).toList();
  }

  Future<void> loadReminders() async {
    _isLoading = true;
    notifyListeners();

    try {
      final maps = await _dbHelper.queryAll('sop_reminders');
      _reminders = maps.map((map) => SopReminder.fromMap(map)).toList();
    } catch (e) {
      debugPrint('Error loading reminders: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int?> createReminder({
    required int sopId,
    required ReminderFrequency frequency,
    required String time,
  }) async {
    try {
      final reminder = SopReminder(
        sopId: sopId,
        frequency: frequency,
        time: time,
        enabled: true,
      );

      final id = await _dbHelper.insert('sop_reminders', reminder.toMap());

      await loadReminders();
      return id;
    } catch (e) {
      debugPrint('Error creating reminder: $e');
      return null;
    }
  }

  Future<void> updateReminder(SopReminder reminder) async {
    try {
      await _dbHelper.update('sop_reminders', reminder.toMap(), 'id = ?', [
        reminder.id,
      ]);

      await loadReminders();
    } catch (e) {
      debugPrint('Error updating reminder: $e');
    }
  }

  Future<void> toggleReminder(int id, bool enabled) async {
    try {
      final reminder = _reminders.firstWhere((r) => r.id == id);
      final updatedReminder = reminder.copyWith(enabled: enabled);
      await updateReminder(updatedReminder);
    } catch (e) {
      debugPrint('Error toggling reminder: $e');
    }
  }

  Future<void> deleteReminder(int id) async {
    try {
      await _dbHelper.delete('sop_reminders', 'id = ?', [id]);
      await loadReminders();
    } catch (e) {
      debugPrint('Error deleting reminder: $e');
    }
  }

  SopReminder? getReminderById(int id) {
    try {
      return _reminders.firstWhere((reminder) => reminder.id == id);
    } catch (e) {
      return null;
    }
  }
}
