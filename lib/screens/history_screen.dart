import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../providers/execution_provider.dart';
import '../providers/sop_provider.dart';
import '../providers/checklist_provider.dart';
import '../providers/company_settings_provider.dart';
import '../services/pdf_report_service.dart';
import '../models/checklist_item.dart';
import '../utils/constants.dart';

class HistoryScreen extends StatefulWidget {
  final int? sopId;

  const HistoryScreen({super.key, this.sopId});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  ExecutionStatus? _filterStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    // Load SOPs first to ensure they're available for display
    await context.read<SopProvider>().loadSops();
    // Then load executions
    await context.read<ExecutionProvider>().loadExecutions(sopId: widget.sopId);
  }

  @override
  Widget build(BuildContext context) {
    final executionProvider = context.watch<ExecutionProvider>();
    final sopProvider = context.watch<SopProvider>();

    var executions = executionProvider.executions;
    if (_filterStatus != null) {
      executions = executions.where((e) => e.status == _filterStatus).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Eksekusi'),
        actions: [
          PopupMenuButton<ExecutionStatus?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (status) {
              setState(() {
                _filterStatus = status;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: null, child: Text('Semua Status')),
              ...ExecutionStatus.values.map((status) {
                return PopupMenuItem(
                  value: status,
                  child: Text(status.displayName),
                );
              }),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: executions.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.history, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada riwayat eksekusi',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                itemCount: executions.length,
                itemBuilder: (context, index) {
                  final execution = executions[index];
                  final sop = sopProvider.getSopById(execution.sopId);

                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: AppConstants.spacingM,
                    ),
                    child: ExpansionTile(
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
                        size: 32,
                      ),
                      trailing: execution.status == ExecutionStatus.completed
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.picture_as_pdf,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Export PDF',
                                  onPressed: () =>
                                      _exportToPDF(context, execution, sop),
                                ),
                                const Icon(Icons.expand_more),
                              ],
                            )
                          : null,
                      title: Text(
                        sop?.title ?? 'SOP tidak ditemukan',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(execution.status.displayName),
                          Text(
                            DateFormat(
                              'dd MMM yyyy, HH:mm',
                            ).format(execution.startedAt),
                            style: const TextStyle(fontSize: 12),
                          ),
                          if (execution.completedAt != null)
                            Text(
                              'Durasi: ${_getDuration(execution.startedAt, execution.completedAt!)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                        ],
                      ),
                      children: [
                        if (execution.notes.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.all(
                              AppConstants.spacingM,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Catatan:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(execution.notes),
                              ],
                            ),
                          ),
                        _ExecutionDetailsList(executionId: execution.id!),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  String _getDuration(DateTime start, DateTime end) {
    final duration = end.difference(start);
    if (duration.inHours > 0) {
      return '${duration.inHours}j ${duration.inMinutes % 60}m';
    }
    return '${duration.inMinutes}m';
  }

  Future<void> _exportToPDF(BuildContext context, execution, sop) async {
    if (sop == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('SOP tidak ditemukan')));
      return;
    }

    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final executionProvider = context.read<ExecutionProvider>();
      final checklistProvider = context.read<ChecklistProvider>();
      final companySettingsProvider = context.read<CompanySettingsProvider>();

      // Load execution items
      await executionProvider.loadExecutionItems(execution.id!);
      final executionItems = executionProvider.getItemsForExecution(
        execution.id!,
      );

      // Load checklist items
      await checklistProvider.loadItemsForSop(execution.sopId);
      final checklistItems = checklistProvider.getItemsForSop(execution.sopId);

      // Generate PDF
      final pdfBytes = await PDFReportService.generateExecutionReport(
        execution: execution,
        sop: sop,
        executionItems: executionItems,
        checklistItems: checklistItems,
        companySettings: companySettingsProvider.settings!,
      );

      // Close loading dialog
      if (context.mounted) {
        Navigator.pop(context);
      }

      // Show PDF preview
      if (context.mounted) {
        await Printing.layoutPdf(
          onLayout: (format) async => pdfBytes,
          name:
              'Laporan_${sop.title}_${DateFormat('yyyyMMdd').format(execution.startedAt)}.pdf',
        );
      }
    } catch (e) {
      // Close loading dialog if still open
      if (context.mounted) {
        Navigator.pop(context);
      }

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error membuat PDF: $e')));
      }
    }
  }
}

class _ExecutionDetailsList extends StatefulWidget {
  final int executionId;

  const _ExecutionDetailsList({required this.executionId});

  @override
  State<_ExecutionDetailsList> createState() => _ExecutionDetailsListState();
}

class _ExecutionDetailsListState extends State<_ExecutionDetailsList> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadItems();
    });
  }

  Future<void> _loadItems() async {
    final executionProvider = context.read<ExecutionProvider>();
    final checklistProvider = context.read<ChecklistProvider>();

    await executionProvider.loadExecutionItems(widget.executionId);

    // Load checklist items for the SOP
    final execution = executionProvider.executions.firstWhere(
      (e) => e.id == widget.executionId,
    );
    await checklistProvider.loadItemsForSop(execution.sopId);
  }

  @override
  Widget build(BuildContext context) {
    final executionProvider = context.watch<ExecutionProvider>();
    final checklistProvider = context.watch<ChecklistProvider>();

    final executionItems = executionProvider.getItemsForExecution(
      widget.executionId,
    );
    final execution = executionProvider.executions.firstWhere(
      (e) => e.id == widget.executionId,
    );

    if (executionItems.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail Checklist:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...executionItems.map((executionItem) {
            final checklistItems = checklistProvider.getItemsForSop(
              execution.sopId,
            );
            final checklistItem = checklistItems.firstWhere(
              (item) => item.id == executionItem.itemId,
              orElse: () => ChecklistItem(
                sopId: execution.sopId,
                title: 'Item tidak ditemukan',
                description: '',
                orderIndex: 0,
              ),
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    executionItem.isChecked
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                    color: executionItem.isChecked ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          checklistItem.title,
                          style: TextStyle(
                            decoration: executionItem.isChecked
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (executionItem.notes.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Catatan: ${executionItem.notes}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
