import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/template_provider.dart';
import '../providers/category_provider.dart';
import '../providers/sop_provider.dart';
import '../providers/checklist_provider.dart';
import '../models/sop.dart';
import '../models/checklist_item.dart';
import '../utils/constants.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    await context.read<TemplateProvider>().loadTemplates();
  }

  @override
  Widget build(BuildContext context) {
    final templateProvider = context.watch<TemplateProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Template SOP')),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: templateProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : templateProvider.templates.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.content_copy, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: AppConstants.spacingM),
                    Text(
                      'Belum ada template',
                      style: TextStyle(
                        fontSize: AppConstants.fontL,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingS),
                    Text(
                      'Simpan SOP sebagai template untuk digunakan kembali',
                      style: TextStyle(
                        fontSize: AppConstants.fontM,
                        color: Colors.grey[500],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                itemCount: templateProvider.templates.length,
                itemBuilder: (context, index) {
                  final template = templateProvider.templates[index];
                  final category = categoryProvider.getCategoryById(
                    template.categoryId,
                  );

                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: AppConstants.spacingM,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: category != null
                            ? Color(int.parse('0x${category.color}'))
                            : Colors.grey,
                        child: const Icon(
                          Icons.content_copy,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        template.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            template.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            category?.name ?? 'Kategori tidak ditemukan',
                            style: TextStyle(
                              fontSize: 12,
                              color: category != null
                                  ? Color(int.parse('0x${category.color}'))
                                  : Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      trailing: PopupMenuButton(
                        icon: const Icon(Icons.more_vert),
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'create',
                            child: Row(
                              children: [
                                Icon(Icons.add),
                                SizedBox(width: 8),
                                Text('Buat SOP dari Template'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red),
                                SizedBox(width: 8),
                                Text(
                                  'Hapus Template',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ],
                        onSelected: (value) async {
                          if (value == 'create') {
                            await _createSopFromTemplate(template.id!);
                          } else if (value == 'delete') {
                            await _deleteTemplate(template.id!);
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _createSopFromTemplate(int templateId) async {
    final templateProvider = context.read<TemplateProvider>();
    final sopProvider = context.read<SopProvider>();
    final checklistProvider = context.read<ChecklistProvider>();

    // Load template items
    await templateProvider.loadTemplateItems(templateId);
    final template = templateProvider.getTemplateById(templateId);
    final items = templateProvider.getItemsForTemplate(templateId);

    if (template == null) return;

    try {
      // Create SOP from template
      await sopProvider.addSop(
        Sop(
          categoryId: template.categoryId,
          title: template.name,
          description: template.description,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      if (sopProvider.sops.isNotEmpty) {
        final newSopId = sopProvider.sops.first.id!;
        // Create checklist items
        for (var item in items) {
          await checklistProvider.addItem(
            ChecklistItem(
              sopId: newSopId,
              title: item.title,
              description: item.description,
              orderIndex: item.orderIndex,
            ),
          );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('SOP berhasil dibuat dari template')),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteTemplate(int templateId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Template'),
        content: const Text('Yakin ingin menghapus template ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<TemplateProvider>().deleteTemplate(templateId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template berhasil dihapus')),
        );
      }
    }
  }
}
