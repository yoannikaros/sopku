import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sop.dart';
import '../models/checklist_item.dart';
import '../models/sop_reminder.dart';
import '../providers/category_provider.dart';
import '../providers/sop_provider.dart';
import '../providers/checklist_provider.dart';
import '../providers/template_provider.dart';
import '../providers/reminder_provider.dart';
import '../utils/constants.dart';

class SopFormScreen extends StatefulWidget {
  final Sop? sop;

  const SopFormScreen({super.key, this.sop});

  @override
  State<SopFormScreen> createState() => _SopFormScreenState();
}

class _SopFormScreenState extends State<SopFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  int? _selectedCategoryId;
  final List<_ChecklistItemData> _checklistItems = [];
  final List<_ReminderData> _reminders = [];

  @override
  void initState() {
    super.initState();
    if (widget.sop != null) {
      _titleController.text = widget.sop!.title;
      _descriptionController.text = widget.sop!.description;
      _selectedCategoryId = widget.sop!.categoryId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadChecklistItems();
        _loadReminders();
      });
    }
  }

  Future<void> _loadChecklistItems() async {
    if (widget.sop?.id == null) return;

    await context.read<ChecklistProvider>().loadItemsForSop(widget.sop!.id!);
    if (!mounted) return;
    final items = context.read<ChecklistProvider>().getItemsForSop(
      widget.sop!.id!,
    );

    setState(() {
      _checklistItems.clear();
      _checklistItems.addAll(
        items.map(
          (item) => _ChecklistItemData(
            id: item.id,
            titleController: TextEditingController(text: item.title),
            descriptionController: TextEditingController(
              text: item.description,
            ),
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    for (var item in _checklistItems) {
      item.titleController.dispose();
      item.descriptionController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.sop == null ? 'Tambah SOP' : 'Edit SOP'),
        actions: [
          if (_checklistItems.isNotEmpty)
            PopupMenuButton(
              icon: const Icon(Icons.more_vert),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'save_template',
                  child: Row(
                    children: [
                      Icon(Icons.save),
                      SizedBox(width: 8),
                      Text('Simpan sebagai Template'),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'save_template') {
                  _saveAsTemplate();
                }
              },
            ),
          IconButton(icon: const Icon(Icons.check), onPressed: _saveSop),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spacingM),
          children: [
            // Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul SOP',
                hintText: 'Masukkan judul SOP',
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Judul tidak boleh kosong';
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spacingM),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                hintText: 'Masukkan deskripsi SOP',
              ),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Deskripsi tidak boleh kosong';
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spacingM),

            // Category
            DropdownButtonFormField<int>(
              initialValue: _selectedCategoryId,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: categoryProvider.categories.map<DropdownMenuItem<int>>((
                category,
              ) {
                return DropdownMenuItem<int>(
                  value: category.id,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: Color(
                          int.parse('0x${category.color}'),
                        ),
                        child: Icon(
                          _getIconData(category.icon),
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingS),
                      Text(category.name),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategoryId = value;
                });
              },
              validator: (value) {
                if (value == null) {
                  return 'Pilih kategori';
                }
                return null;
              },
            ),
            const SizedBox(height: AppConstants.spacingL),

            // Checklist Items Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Checklist Items',
                  style: TextStyle(
                    fontSize: AppConstants.fontL,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addChecklistItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Item'),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingS),

            // Checklist Items List
            if (_checklistItems.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingL),
                  child: Center(
                    child: Text(
                      'Belum ada checklist item.\nTap "Tambah Item" untuk menambahkan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                ),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _checklistItems.length,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) {
                      newIndex -= 1;
                    }
                    final item = _checklistItems.removeAt(oldIndex);
                    _checklistItems.insert(newIndex, item);
                  });
                },
                itemBuilder: (context, index) {
                  final item = _checklistItems[index];
                  return Card(
                    key: ValueKey(item.hashCode),
                    margin: const EdgeInsets.only(
                      bottom: AppConstants.spacingS,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingM),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.drag_handle, color: Colors.grey[600]),
                              const SizedBox(width: AppConstants.spacingS),
                              Expanded(
                                child: Text(
                                  'Item ${index + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => _removeChecklistItem(index),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spacingS),
                          TextFormField(
                            controller: item.titleController,
                            decoration: const InputDecoration(
                              labelText: 'Judul Item',
                              hintText: 'Masukkan judul item',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Judul item tidak boleh kosong';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppConstants.spacingS),
                          TextFormField(
                            controller: item.descriptionController,
                            decoration: const InputDecoration(
                              labelText: 'Deskripsi (opsional)',
                              hintText: 'Masukkan deskripsi item',
                            ),
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: AppConstants.spacingL),

            // Reminders Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pengingat',
                  style: TextStyle(
                    fontSize: AppConstants.fontL,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addReminder,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Pengingat'),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingS),

            if (_reminders.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingL),
                  child: Center(
                    child: Text(
                      'Belum ada pengingat.\nTap "Tambah Pengingat" untuk menambahkan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                ),
              )
            else
              ...(_reminders.asMap().entries.map((entry) {
                final index = entry.key;
                final reminder = entry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: AppConstants.spacingS),
                  child: ListTile(
                    leading: const Icon(Icons.notifications_active),
                    title: Text(reminder.frequency.displayName),
                    subtitle: Text('Waktu: ${reminder.time}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeReminder(index),
                    ),
                  ),
                );
              })),
          ],
        ),
      ),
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

  void _addChecklistItem() {
    setState(() {
      _checklistItems.add(
        _ChecklistItemData(
          titleController: TextEditingController(),
          descriptionController: TextEditingController(),
        ),
      );
    });
  }

  void _removeChecklistItem(int index) {
    setState(() {
      final item = _checklistItems.removeAt(index);
      item.titleController.dispose();
      item.descriptionController.dispose();
    });
  }

  Future<void> _loadReminders() async {
    if (widget.sop?.id == null) return;

    await context.read<ReminderProvider>().loadReminders();
    if (!mounted) return;

    final reminderProvider = context.read<ReminderProvider>();
    final sopReminders = reminderProvider.getRemindersForSop(widget.sop!.id!);

    setState(() {
      _reminders.clear();
      _reminders.addAll(
        sopReminders.map(
          (reminder) => _ReminderData(
            id: reminder.id,
            frequency: reminder.frequency,
            time: reminder.time,
          ),
        ),
      );
    });
  }

  Future<void> _addReminder() async {
    ReminderFrequency? selectedFrequency = ReminderFrequency.daily;
    TimeOfDay selectedTime = TimeOfDay.now();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tambah Pengingat'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Frekuensi:'),
              const SizedBox(height: 8),
              DropdownButtonFormField<ReminderFrequency>(
                value: selectedFrequency,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: ReminderFrequency.values.map((freq) {
                  return DropdownMenuItem(
                    value: freq,
                    child: Text(freq.displayName),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedFrequency = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              const Text('Waktu:'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: selectedTime,
                  );
                  if (time != null) {
                    setState(() {
                      selectedTime = time;
                    });
                  }
                },
                icon: const Icon(Icons.access_time),
                label: Text(selectedTime.format(context)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && selectedFrequency != null) {
      setState(() {
        _reminders.add(
          _ReminderData(
            frequency: selectedFrequency!,
            time:
                '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
          ),
        );
      });
    }
  }

  void _removeReminder(int index) {
    setState(() {
      _reminders.removeAt(index);
    });
  }

  Future<void> _saveSop() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_checklistItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 checklist item')),
      );
      return;
    }

    try {
      final sopProvider = context.read<SopProvider>();
      final checklistProvider = context.read<ChecklistProvider>();
      final reminderProvider = context.read<ReminderProvider>();

      final sop = Sop(
        id: widget.sop?.id,
        categoryId: _selectedCategoryId!,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        createdAt: widget.sop?.createdAt,
        updatedAt: DateTime.now(),
      );

      int sopId;
      if (widget.sop == null) {
        // Create new SOP
        await sopProvider.addSop(sop);
        sopId = sopProvider.sops.first.id!;
      } else {
        // Update existing SOP
        await sopProvider.updateSop(sop);
        sopId = widget.sop!.id!;

        // Delete old checklist items
        await checklistProvider.deleteAllItemsForSop(sopId);

        // Delete old reminders
        final oldReminders = reminderProvider.getRemindersForSop(sopId);
        for (var reminder in oldReminders) {
          await reminderProvider.deleteReminder(reminder.id!);
        }
      }

      // Add checklist items
      for (int i = 0; i < _checklistItems.length; i++) {
        final itemData = _checklistItems[i];
        final item = ChecklistItem(
          sopId: sopId,
          title: itemData.titleController.text.trim(),
          description: itemData.descriptionController.text.trim(),
          orderIndex: i,
        );
        await checklistProvider.addItem(item);
      }

      // Add reminders
      for (var reminderData in _reminders) {
        await reminderProvider.createReminder(
          sopId: sopId,
          frequency: reminderData.frequency,
          time: reminderData.time,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.sop == null
                  ? 'SOP berhasil ditambahkan'
                  : 'SOP berhasil diupdate',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _saveAsTemplate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_checklistItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 checklist item')),
      );
      return;
    }

    try {
      final templateProvider = context.read<TemplateProvider>();

      final checklistItems = _checklistItems.map((item) {
        return {
          'title': item.titleController.text.trim(),
          'description': item.descriptionController.text.trim(),
        };
      }).toList();

      await templateProvider.createTemplate(
        name: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        categoryId: _selectedCategoryId!,
        checklistItems: checklistItems,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template berhasil disimpan')),
        );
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

class _ChecklistItemData {
  final int? id;
  final TextEditingController titleController;
  final TextEditingController descriptionController;

  _ChecklistItemData({
    this.id,
    required this.titleController,
    required this.descriptionController,
  });
}

class _ReminderData {
  final int? id;
  final ReminderFrequency frequency;
  final String time;

  _ReminderData({this.id, required this.frequency, required this.time});
}
