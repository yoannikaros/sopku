import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sop_checklist.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // Initialize FFI
    sqfliteFfiInit();

    final dbFactory = databaseFactoryFfi;
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final String dbPath = join(appDocDir.path, filePath);

    return await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Categories table
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color TEXT NOT NULL,
        icon TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // SOPs table
    await db.execute('''
      CREATE TABLE sops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
      )
    ''');

    // Checklist Items table
    await db.execute('''
      CREATE TABLE checklist_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sop_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        order_index INTEGER NOT NULL,
        FOREIGN KEY (sop_id) REFERENCES sops (id) ON DELETE CASCADE
      )
    ''');

    // Checklist Executions table
    await db.execute('''
      CREATE TABLE checklist_executions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sop_id INTEGER NOT NULL,
        started_at TEXT NOT NULL,
        completed_at TEXT,
        status TEXT NOT NULL,
        notes TEXT NOT NULL,
        FOREIGN KEY (sop_id) REFERENCES sops (id) ON DELETE CASCADE
      )
    ''');

    // Execution Items table
    await db.execute('''
      CREATE TABLE execution_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        execution_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        is_checked INTEGER NOT NULL DEFAULT 0,
        checked_at TEXT,
        notes TEXT NOT NULL,
        FOREIGN KEY (execution_id) REFERENCES checklist_executions (id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES checklist_items (id) ON DELETE CASCADE
      )
    ''');

    // Insert default categories
    await db.insert('categories', {
      'name': 'Umum',
      'color': 'FF9C27B0',
      'icon': 'work',
      'created_at': DateTime.now().toIso8601String(),
    });

    await db.insert('categories', {
      'name': 'Keamanan',
      'color': 'FFF44336',
      'icon': 'security',
      'created_at': DateTime.now().toIso8601String(),
    });

    await db.insert('categories', {
      'name': 'Kebersihan',
      'color': 'FF4CAF50',
      'icon': 'cleaning_services',
      'created_at': DateTime.now().toIso8601String(),
    });

    await db.insert('categories', {
      'name': 'Administrasi',
      'color': 'FF2196F3',
      'icon': 'description',
      'created_at': DateTime.now().toIso8601String(),
    });

    // Company Settings table
    await db.execute('''
      CREATE TABLE company_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        company_name TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Insert default company settings
    await db.insert('company_settings', {
      'company_name': 'Perusahaan Saya',
      'updated_at': DateTime.now().toIso8601String(),
    });

    // SOP Templates table
    await db.execute('''
      CREATE TABLE sop_templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
      )
    ''');

    // Template Checklist Items table
    await db.execute('''
      CREATE TABLE template_checklist_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        template_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        order_index INTEGER NOT NULL,
        FOREIGN KEY (template_id) REFERENCES sop_templates (id) ON DELETE CASCADE
      )
    ''');

    // SOP Reminders table
    await db.execute('''
      CREATE TABLE sop_reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sop_id INTEGER NOT NULL,
        frequency TEXT NOT NULL,
        time TEXT NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1,
        last_triggered TEXT,
        FOREIGN KEY (sop_id) REFERENCES sops (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add company_settings table for version 2
      await db.execute('''
        CREATE TABLE company_settings (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          company_name TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      // Insert default company settings
      await db.insert('company_settings', {
        'company_name': 'Perusahaan Saya',
        'updated_at': DateTime.now().toIso8601String(),
      });
    }

    if (oldVersion < 3) {
      // Add templates and reminders tables for version 3
      await db.execute('''
        CREATE TABLE sop_templates (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          description TEXT NOT NULL,
          category_id INTEGER NOT NULL,
          created_at TEXT NOT NULL,
          FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
        )
      ''');

      await db.execute('''
        CREATE TABLE template_checklist_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          template_id INTEGER NOT NULL,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          order_index INTEGER NOT NULL,
          FOREIGN KEY (template_id) REFERENCES sop_templates (id) ON DELETE CASCADE
        )
      ''');

      await db.execute('''
        CREATE TABLE sop_reminders (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sop_id INTEGER NOT NULL,
          frequency TEXT NOT NULL,
          time TEXT NOT NULL,
          enabled INTEGER NOT NULL DEFAULT 1,
          last_triggered TEXT,
          FOREIGN KEY (sop_id) REFERENCES sops (id) ON DELETE CASCADE
        )
      ''');
    }
  }

  // Generic CRUD operations
  Future<int> insert(String table, Map<String, dynamic> row) async {
    final db = await database;
    return await db.insert(table, row);
  }

  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    final db = await database;
    return await db.query(table);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
  }) async {
    final db = await database;
    return await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
    );
  }

  Future<int> update(
    String table,
    Map<String, dynamic> row,
    String where,
    List<dynamic> whereArgs,
  ) async {
    final db = await database;
    return await db.update(table, row, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(
    String table,
    String where,
    List<dynamic> whereArgs,
  ) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }

  // Export database to JSON
  Future<Map<String, dynamic>> exportToJson() async {
    final db = await database;

    final categories = await db.query('categories');
    final sops = await db.query('sops');
    final checklistItems = await db.query('checklist_items');
    final executions = await db.query('checklist_executions');
    final executionItems = await db.query('execution_items');
    final companySettings = await db.query('company_settings');

    return {
      'version': 2,
      'exported_at': DateTime.now().toIso8601String(),
      'categories': categories,
      'sops': sops,
      'checklist_items': checklistItems,
      'checklist_executions': executions,
      'execution_items': executionItems,
      'company_settings': companySettings,
    };
  }

  // Import database from JSON
  Future<void> importFromJson(Map<String, dynamic> data) async {
    final db = await database;

    // Clear existing data
    await db.delete('execution_items');
    await db.delete('checklist_executions');
    await db.delete('checklist_items');
    await db.delete('sops');
    await db.delete('categories');
    await db.delete('company_settings');

    // Import categories
    for (var category in data['categories'] as List) {
      await db.insert('categories', category as Map<String, dynamic>);
    }

    // Import SOPs
    for (var sop in data['sops'] as List) {
      await db.insert('sops', sop as Map<String, dynamic>);
    }

    // Import checklist items
    for (var item in data['checklist_items'] as List) {
      await db.insert('checklist_items', item as Map<String, dynamic>);
    }

    // Import executions
    if (data.containsKey('checklist_executions')) {
      for (var execution in data['checklist_executions'] as List) {
        await db.insert(
          'checklist_executions',
          execution as Map<String, dynamic>,
        );
      }
    }

    // Import execution items
    if (data.containsKey('execution_items')) {
      for (var item in data['execution_items'] as List) {
        await db.insert('execution_items', item as Map<String, dynamic>);
      }
    }

    // Import company settings
    if (data.containsKey('company_settings')) {
      for (var settings in data['company_settings'] as List) {
        await db.insert('company_settings', settings as Map<String, dynamic>);
      }
    } else {
      // If no company settings in backup, create default
      await db.insert('company_settings', {
        'company_name': 'Perusahaan Saya',
        'updated_at': DateTime.now().toIso8601String(),
      });
    }
  }
}
