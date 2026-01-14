import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/sop.dart';
import '../providers/category_provider.dart';
import '../providers/checklist_provider.dart';
import '../providers/sop_provider.dart';
import '../providers/execution_provider.dart';
import '../providers/template_provider.dart';
import '../utils/constants.dart';
import 'sop_form_screen.dart';
import 'execution_screen.dart';
import 'history_screen.dart';

class SopDetailScreen extends StatefulWidget {
  final Sop sop;

  const SopDetailScreen({super.key, required this.sop});

  @override
  State<SopDetailScreen> createState() => _SopDetailScreenState();
}

class _SopDetailScreenState extends State<SopDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    await Future.wait([
      context.read<ChecklistProvider>().loadItemsForSop(widget.sop.id!),
      context.read<ExecutionProvider>().loadExecutions(sopId: widget.sop.id!),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final checklistProvider = context.watch<ChecklistProvider>();
    final executionProvider = context.watch<ExecutionProvider>();

    final category = categoryProvider.getCategoryById(widget.sop.categoryId);
    final items = checklistProvider.getItemsForSop(widget.sop.id!);
    final executions = executionProvider.executions
        .where((e) => e.sopId == widget.sop.id)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail SOP'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SopFormScreen(sop: widget.sop),
                    ),
                  ).then((_) {
                    _loadData();
                    setState(() {});
                  });
                  break;
                case 'save_template':
                  _saveAsTemplate();
                  break;
                case 'delete':
                  _confirmDelete();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit),
                    SizedBox(width: 8),
                    Text('Edit SOP'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'save_template',
                child: Row(
                  children: [
                    Icon(Icons.content_copy),
                    SizedBox(width: 8),
                    Text('Simpan sebagai Template'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Hapus SOP', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Card(
              margin: const EdgeInsets.all(AppConstants.spacingM),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: category != null
                              ? Color(int.parse('0x${category.color}'))
                              : Colors.grey,
                          child: Icon(
                            _getIconData(category?.icon ?? 'work'),
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingM),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.sop.title,
                                style: const TextStyle(
                                  fontSize: AppConstants.fontXL,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                category?.name ?? 'Tidak ada kategori',
                                style: TextStyle(
                                  fontSize: AppConstants.fontM,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingM),
                    Text(
                      widget.sop.description,
                      style: const TextStyle(fontSize: AppConstants.fontM),
                    ),
                    const SizedBox(height: AppConstants.spacingM),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: AppConstants.spacingXS),
                        Text(
                          'Dibuat: ${DateFormat('dd MMM yyyy, HH:mm').format(widget.sop.createdAt)}',
                          style: TextStyle(
                            fontSize: AppConstants.fontS,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Checklist Items
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingM,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Checklist (${items.length} item)',
                    style: const TextStyle(
                      fontSize: AppConstants.fontL,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spacingS),

            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                child: Center(
                  child: Text(
                    'Belum ada checklist item',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingM,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: AppConstants.spacingS,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text(item.title),
                      subtitle: item.description.isNotEmpty
                          ? Text(item.description)
                          : null,
                    ),
                  );
                },
              ),

            const SizedBox(height: AppConstants.spacingL),

            // Recent Executions
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingM,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Riwayat Eksekusi (${executions.length})',
                    style: const TextStyle(
                      fontSize: AppConstants.fontL,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (executions.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HistoryScreen(sopId: widget.sop.id),
                          ),
                        );
                      },
                      child: const Text('Lihat Semua'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spacingS),

            if (executions.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                child: Center(
                  child: Text(
                    'Belum ada riwayat eksekusi',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingM,
                ),
                itemCount: executions.take(5).length,
                itemBuilder: (context, index) {
                  final execution = executions[index];
                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: AppConstants.spacingS,
                    ),
                    child: ListTile(
                      leading: Icon(
                        execution.status == ExecutionStatus.completed
                            ? Icons.check_circle
                            : execution.status == ExecutionStatus.cancelled
                            ? Icons.cancel
                            : Icons.pending,
                        color: execution.status == ExecutionStatus.completed
                            ? Colors.green
                            : execution.status == ExecutionStatus.cancelled
                            ? Colors.red
                            : Colors.orange,
                      ),
                      title: Text(execution.status.displayName),
                      subtitle: Text(
                        DateFormat(
                          'dd MMM yyyy, HH:mm',
                        ).format(execution.startedAt),
                      ),
                      trailing: execution.completedAt != null
                          ? Text(
                              'Durasi: ${_getDuration(execution.startedAt, execution.completedAt!)}',
                              style: const TextStyle(
                                fontSize: AppConstants.fontS,
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),

            const SizedBox(height: AppConstants.spacingXL),
          ],
        ),
      ),
      floatingActionButton: items.isNotEmpty
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => _startExecution(),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Mulai Checklist'),
            )
          : null,
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'work':
        return Icons.work;
      case 'security':
        return Icons.security;
      case 'cleaning_services':
        return Icons.cleaning_services;
      case 'description':
        return Icons.description;
      default:
        return Icons.work;
    }
  }

  String _getDuration(DateTime start, DateTime end) {
    final duration = end.difference(start);
    if (duration.inHours > 0) {
      return '${duration.inHours}j ${duration.inMinutes % 60}m';
    }
    return '${duration.inMinutes}m';
  }

  Future<void> _startExecution() async {
    final checklistProvider = context.read<ChecklistProvider>();
    final executionProvider = context.read<ExecutionProvider>();

    final items = checklistProvider.getItemsForSop(widget.sop.id!);
    if (items.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Tidak ada checklist item')));
      return;
    }

    try {
      final executionId = await executionProvider.startExecution(
        widget.sop.id!,
        items.map((i) => i.id!).toList(),
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ExecutionScreen(
              executionId: executionId,
              sopTitle: widget.sop.title,
            ),
          ),
        ).then((_) => _loadData());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus SOP'),
        content: const Text('Apakah Anda yakin ingin menghapus SOP ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<SopProvider>().deleteSop(widget.sop.id!);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('SOP berhasil dihapus')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  Future<void> _saveAsTemplate() async {
    final checklistProvider = context.read<ChecklistProvider>();
    final items = checklistProvider.getItemsForSop(widget.sop.id!);

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat menyimpan template tanpa checklist items'),
        ),
      );
      return;
    }

    // Show dialog to confirm and optionally edit template name
    final nameController = TextEditingController(text: widget.sop.title);
    final descController = TextEditingController(text: widget.sop.description);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan sebagai Template'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Template akan menyimpan SOP beserta semua checklist items.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Template',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Template',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final templateProvider = context.read<TemplateProvider>();

        // Convert checklist items to map format
        final checklistItemsMap = items.map((item) {
          return {'title': item.title, 'description': item.description};
        }).toList();

        final templateId = await templateProvider.saveAsTemplate(
          sopId: widget.sop.id!,
          name: nameController.text.trim(),
          description: descController.text.trim(),
          categoryId: widget.sop.categoryId,
          checklistItems: checklistItemsMap,
        );

        nameController.dispose();
        descController.dispose();

        if (mounted) {
          if (templateId != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Template berhasil disimpan'),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Gagal menyimpan template'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        nameController.dispose();
        descController.dispose();

        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    } else {
      nameController.dispose();
      descController.dispose();
    }
  }
}
