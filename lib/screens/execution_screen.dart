import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/execution_provider.dart';
import '../providers/checklist_provider.dart';
import '../models/checklist_item.dart';
import '../utils/constants.dart';

class ExecutionScreen extends StatefulWidget {
  final int executionId;
  final String sopTitle;

  const ExecutionScreen({
    super.key,
    required this.executionId,
    required this.sopTitle,
  });

  @override
  State<ExecutionScreen> createState() => _ExecutionScreenState();
}

class _ExecutionScreenState extends State<ExecutionScreen> {
  final Map<int, TextEditingController> _notesControllers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final executionProvider = context.read<ExecutionProvider>();
    final checklistProvider = context.read<ChecklistProvider>();

    // First load all executions to get the current execution details
    await executionProvider.loadExecutions();

    // Find the current execution
    final execution = executionProvider.executions.firstWhere(
      (e) => e.id == widget.executionId,
    );

    // Set it as current execution
    executionProvider.setCurrentExecution(execution);

    // Load execution items
    await executionProvider.loadExecutionItems(widget.executionId);

    // Load checklist items for the SOP
    await checklistProvider.loadItemsForSop(execution.sopId);
  }

  @override
  void dispose() {
    for (var controller in _notesControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final executionProvider = context.watch<ExecutionProvider>();
    final checklistProvider = context.watch<ChecklistProvider>();

    final executionItems = executionProvider.getItemsForExecution(
      widget.executionId,
    );
    final progress = executionProvider.getProgress(widget.executionId);
    final checkedCount = executionItems.where((i) => i.isChecked).length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _confirmExit();
        if (shouldPop == true && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Eksekusi Checklist'),
          actions: [
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _cancelExecution(),
            ),
          ],
        ),
        body: Column(
          children: [
            // Progress Header
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingM),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Column(
                children: [
                  Text(
                    widget.sopTitle,
                    style: TextStyle(
                      fontSize: AppConstants.fontXL,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    '$checkedCount / ${executionItems.length} item selesai (${(progress * 100).toInt()}%)',
                    style: TextStyle(
                      fontSize: AppConstants.fontM,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),

            // Checklist Items
            Expanded(
              child: executionItems.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      padding: const EdgeInsets.all(AppConstants.spacingM),
                      itemCount: executionItems.length,
                      itemBuilder: (context, index) {
                        final executionItem = executionItems[index];
                        // Get checklist items for this SOP
                        final checklistItems = checklistProvider.getItemsForSop(
                          executionProvider.currentExecution?.sopId ?? 0,
                        );

                        // Check if checklist items are loaded
                        if (checklistItems.isEmpty) {
                          return const Card(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          );
                        }

                        // Try to find the checklist item
                        ChecklistItem? checklistItem;
                        try {
                          checklistItem = checklistItems.firstWhere(
                            (item) => item.id == executionItem.itemId,
                          );
                        } catch (e) {
                          // Item not found - this can happen if checklist items were deleted
                          debugPrint(
                            'WARNING: Checklist item ${executionItem.itemId} not found',
                          );
                          debugPrint(
                            'Available items: ${checklistItems.map((e) => e.id).toList()}',
                          );

                          // Skip this item by returning an empty container
                          return Card(
                            margin: const EdgeInsets.only(
                              bottom: AppConstants.spacingM,
                            ),
                            color: Colors.orange.shade50,
                            child: ListTile(
                              leading: const Icon(
                                Icons.warning,
                                color: Colors.orange,
                              ),
                              title: const Text('Item tidak ditemukan'),
                              subtitle: Text(
                                'Checklist item (ID: ${executionItem.itemId}) telah dihapus',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          );
                        }

                        // Initialize notes controller if not exists
                        _notesControllers.putIfAbsent(
                          executionItem.id!,
                          () =>
                              TextEditingController(text: executionItem.notes),
                        );

                        return Card(
                          margin: const EdgeInsets.only(
                            bottom: AppConstants.spacingM,
                          ),
                          child: Column(
                            children: [
                              CheckboxListTile(
                                value: executionItem.isChecked,
                                onChanged: (value) {
                                  _toggleItem(
                                    executionItem.id!,
                                    executionItem.itemId,
                                    value ?? false,
                                  );
                                },
                                title: Text(
                                  checklistItem.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    decoration: executionItem.isChecked
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                subtitle: checklistItem.description.isNotEmpty
                                    ? Text(checklistItem.description)
                                    : null,
                                secondary: CircleAvatar(
                                  backgroundColor: executionItem.isChecked
                                      ? Colors.green
                                      : Colors.grey,
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),

                              // Notes Section
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppConstants.spacingM,
                                  vertical: AppConstants.spacingS,
                                ),
                                child: TextField(
                                  controller:
                                      _notesControllers[executionItem.id],
                                  decoration: const InputDecoration(
                                    labelText: 'Catatan (opsional)',
                                    hintText:
                                        'Tambahkan catatan untuk item ini',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  maxLines: 2,
                                  onChanged: (value) {
                                    _updateNotes(
                                      executionItem.id!,
                                      executionItem.itemId,
                                      value,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingM),
            child: ElevatedButton(
              onPressed: progress == 1.0 ? _completeExecution : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: AppConstants.spacingM,
                ),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text(
                'Selesaikan Checklist',
                style: TextStyle(
                  fontSize: AppConstants.fontL,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleItem(
    int executionItemId,
    int itemId,
    bool isChecked,
  ) async {
    final executionProvider = context.read<ExecutionProvider>();
    final notes = _notesControllers[executionItemId]?.text ?? '';

    try {
      await executionProvider.toggleItemCheck(
        widget.executionId,
        itemId,
        isChecked,
        notes: notes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _updateNotes(
    int executionItemId,
    int itemId,
    String notes,
  ) async {
    final executionProvider = context.read<ExecutionProvider>();
    final executionItem = executionProvider
        .getItemsForExecution(widget.executionId)
        .firstWhere((item) => item.id == executionItemId);

    try {
      await executionProvider.toggleItemCheck(
        widget.executionId,
        itemId,
        executionItem.isChecked,
        notes: notes,
      );
    } catch (e) {
      // Silent fail for notes update
    }
  }

  Future<void> _completeExecution() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Selesaikan Checklist'),
        content: const Text('Apakah Anda yakin semua item sudah selesai?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<ExecutionProvider>().completeExecution(
          widget.executionId,
        );
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Checklist berhasil diselesaikan!'),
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
      }
    }
  }

  Future<void> _cancelExecution() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Eksekusi'),
        content: const Text(
          'Apakah Anda yakin ingin membatalkan eksekusi ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<ExecutionProvider>().cancelExecution(
          widget.executionId,
        );
        if (mounted) {
          Navigator.pop(context);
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

  Future<bool?> _confirmExit() async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Eksekusi'),
        content: const Text('Progress Anda akan tersimpan. Lanjutkan keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
