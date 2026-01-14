import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/company_settings.dart';

class CompanySettingsProvider with ChangeNotifier {
  CompanySettings? _settings;
  bool _isLoading = false;

  CompanySettings? get settings => _settings;
  bool get isLoading => _isLoading;

  String get companyName => _settings?.companyName ?? 'Perusahaan Saya';

  Future<void> loadSettings() async {
    _isLoading = true;
    notifyListeners();

    try {
      final dbHelper = DatabaseHelper.instance;
      final results = await dbHelper.queryAll('company_settings');

      if (results.isNotEmpty) {
        _settings = CompanySettings.fromMap(results.first);
      } else {
        // Create default settings if not exists
        _settings = CompanySettings(companyName: 'Perusahaan Saya');
        await _saveSettings(_settings!);
      }
    } catch (e) {
      debugPrint('Error loading company settings: $e');
      _settings = CompanySettings(companyName: 'Perusahaan Saya');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateCompanyName(String newName) async {
    if (newName.trim().isEmpty) {
      throw Exception('Nama perusahaan tidak boleh kosong');
    }

    final updatedSettings = (_settings ?? CompanySettings(companyName: newName))
        .copyWith(companyName: newName.trim(), updatedAt: DateTime.now());

    await _saveSettings(updatedSettings);
    _settings = updatedSettings;
    notifyListeners();
  }

  Future<void> _saveSettings(CompanySettings settings) async {
    final dbHelper = DatabaseHelper.instance;
    final map = settings.toMap();
    map.remove('id'); // Remove id for insert/update

    if (settings.id == null) {
      // Insert new
      final id = await dbHelper.insert('company_settings', map);
      _settings = settings.copyWith(id: id);
    } else {
      // Update existing
      await dbHelper.update('company_settings', map, 'id = ?', [settings.id]);
    }
  }
}
