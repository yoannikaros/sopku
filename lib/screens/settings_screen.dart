import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../utils/constants.dart';
import '../providers/company_settings_provider.dart';
import 'privacy_policy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          // Company Settings Section
          _SectionHeader(title: 'Pengaturan Perusahaan'),
          Consumer<CompanySettingsProvider>(
            builder: (context, provider, child) {
              return ListTile(
                leading: const Icon(Icons.business),
                title: const Text('Nama Perusahaan'),
                subtitle: Text(provider.companyName),
                trailing: const Icon(Icons.chevron_right),
                onTap: _isLoading ? null : _editCompanyName,
              );
            },
          ),

          const SizedBox(height: AppConstants.spacingL),

          // Data Management Section
          _SectionHeader(title: 'Manajemen Data'),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Export Data'),
            subtitle: const Text('Export semua data ke file JSON'),
            trailing: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: _isLoading ? null : _exportData,
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Import Data'),
            subtitle: const Text('Import data dari file JSON'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _isLoading ? null : _importData,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text(
              'Hapus Semua Data',
              style: TextStyle(color: Colors.red),
            ),
            subtitle: const Text('Hapus semua SOP dan riwayat'),
            trailing: const Icon(Icons.chevron_right, color: Colors.red),
            onTap: _isLoading ? null : _clearAllData,
          ),

          const SizedBox(height: AppConstants.spacingL),

          // About Section
          _SectionHeader(title: 'Tentang Aplikasi'),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('Versi Aplikasi'),
            subtitle: Text(AppConstants.appVersion),
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Nama Aplikasi'),
            subtitle: Text(AppConstants.appName),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip),
            title: const Text('Kebijakan Privasi'),
            subtitle: const Text('Informasi tentang privasi dan keamanan data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PrivacyPolicyScreen(),
                ),
              );
            },
          ),

          const SizedBox(height: AppConstants.spacingL),

          Padding(
            padding: const EdgeInsets.all(AppConstants.spacingM),
            child: Text(
              'Aplikasi SOP Karyawan adalah aplikasi offline untuk mengelola Standard Operating Procedure dan checklist kerja.',
              style: TextStyle(
                fontSize: AppConstants.fontS,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportData() async {
    setState(() => _isLoading = true);

    try {
      final dbHelper = DatabaseHelper.instance;
      final data = await dbHelper.exportToJson();

      // Convert to JSON string
      final jsonString = const JsonEncoder.withIndent('  ').convert(data);

      // Save to temporary file
      final directory = await getTemporaryDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'sop_backup_$timestamp.json';
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(jsonString);

      // Share file
      await Share.shareXFiles([
        XFile(file.path),
      ], subject: 'SOP Backup - $timestamp');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data berhasil di-export'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error export data: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _importData() async {
    try {
      // Pick file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.single.path == null) {
        return;
      }

      setState(() => _isLoading = true);

      // Read file
      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      final data = jsonDecode(jsonString) as Map<String, dynamic>;

      // Confirm import
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import Data'),
          content: const Text(
            'Import akan menghapus semua data yang ada dan menggantinya dengan data dari file. Lanjutkan?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );

      if (confirmed != true) {
        setState(() => _isLoading = false);
        return;
      }

      // Import data
      final dbHelper = DatabaseHelper.instance;
      await dbHelper.importFromJson(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data berhasil di-import. Silakan restart aplikasi.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error import data: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _clearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Semua Data'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus SEMUA data? Tindakan ini tidak dapat dibatalkan!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    try {
      final dbHelper = DatabaseHelper.instance;
      await dbHelper.importFromJson({
        'version': 1,
        'exported_at': DateTime.now().toIso8601String(),
        'categories': [],
        'sops': [],
        'checklist_items': [],
        'checklist_executions': [],
        'execution_items': [],
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Semua data berhasil dihapus. Silakan restart aplikasi.',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error menghapus data: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _editCompanyName() async {
    final provider = context.read<CompanySettingsProvider>();
    final controller = TextEditingController(text: provider.companyName);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Nama Perusahaan'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Nama Perusahaan',
            hintText: 'Masukkan nama perusahaan',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                Navigator.pop(context, newName);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      setState(() => _isLoading = true);
      try {
        await provider.updateCompanyName(result);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nama perusahaan berhasil diubah'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      } finally {
        setState(() => _isLoading = false);
      }
    }

    // Dispose controller after all processing is complete
    controller.dispose();
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingM,
        AppConstants.spacingL,
        AppConstants.spacingM,
        AppConstants.spacingS,
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: AppConstants.fontM,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
