import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../models/checklist_execution.dart';
import '../models/sop.dart';
import '../models/execution_item.dart';
import '../models/checklist_item.dart';
import '../models/company_settings.dart';
import '../utils/constants.dart';

class PDFReportService {
  static Future<Uint8List> generateExecutionReport({
    required ChecklistExecution execution,
    required Sop sop,
    required List<ExecutionItem> executionItems,
    required List<ChecklistItem> checklistItems,
    required CompanySettings companySettings,
  }) async {
    // Initialize Indonesian locale data
    await initializeDateFormatting('id_ID', null);

    final pdf = pw.Document();

    // Calculate statistics
    final totalItems = executionItems.length;
    final checkedItems = executionItems.where((item) => item.isChecked).length;
    final completionRate = totalItems > 0
        ? (checkedItems / totalItems * 100)
        : 0;

    // Format dates
    final dateFormat = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID');
    final startedAtStr = dateFormat.format(execution.startedAt);
    final completedAtStr = execution.completedAt != null
        ? dateFormat.format(execution.completedAt!)
        : '-';

    // Calculate duration
    String duration = '-';
    if (execution.completedAt != null) {
      final diff = execution.completedAt!.difference(execution.startedAt);
      if (diff.inHours > 0) {
        duration = '${diff.inHours} jam ${diff.inMinutes % 60} menit';
      } else {
        duration = '${diff.inMinutes} menit';
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 20),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(width: 2, color: PdfColors.purple),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  companySettings.companyName,
                  style: pw.TextStyle(
                    fontSize: AppConstants.pdfTitleFontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.purple,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'LAPORAN EKSEKUSI SOP',
                  style: pw.TextStyle(
                    fontSize: AppConstants.pdfHeaderFontSize,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // SOP Information Section
          pw.Container(
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Nama SOP', sop.title),
                pw.SizedBox(height: 8),
                _buildInfoRow('Deskripsi', sop.description),
                pw.SizedBox(height: 8),
                _buildInfoRow('Status', execution.status.displayName),
                pw.SizedBox(height: 8),
                _buildInfoRow('Waktu Mulai', startedAtStr),
                pw.SizedBox(height: 8),
                _buildInfoRow('Waktu Selesai', completedAtStr),
                pw.SizedBox(height: 8),
                _buildInfoRow('Durasi', duration),
                pw.SizedBox(height: 8),
                _buildInfoRow(
                  'Tingkat Penyelesaian',
                  '$checkedItems/$totalItems item (${completionRate.toStringAsFixed(1)}%)',
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // Checklist Items Table
          pw.Text(
            'Detail Checklist',
            style: pw.TextStyle(
              fontSize: AppConstants.pdfHeaderFontSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 10),

          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400),
            columnWidths: {
              0: const pw.FixedColumnWidth(30),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FixedColumnWidth(60),
              3: const pw.FlexColumnWidth(2),
            },
            children: [
              // Header row
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.purple),
                children: [
                  _buildTableHeader('No'),
                  _buildTableHeader('Item Checklist'),
                  _buildTableHeader('Status'),
                  _buildTableHeader('Catatan'),
                ],
              ),
              // Data rows
              ...executionItems.asMap().entries.map((entry) {
                final index = entry.key;
                final executionItem = entry.value;
                final checklistItem = checklistItems.firstWhere(
                  (item) => item.id == executionItem.itemId,
                  orElse: () => ChecklistItem(
                    sopId: sop.id!,
                    title: 'Item tidak ditemukan',
                    description: '',
                    orderIndex: 0,
                  ),
                );

                return pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: index % 2 == 0 ? PdfColors.white : PdfColors.grey50,
                  ),
                  children: [
                    _buildTableCell('${index + 1}'),
                    _buildTableCell(
                      checklistItem.title,
                      bold: true,
                      subtitle: checklistItem.description.isNotEmpty
                          ? checklistItem.description
                          : null,
                    ),
                    _buildTableCell(
                      executionItem.isChecked ? '✓ Selesai' : '○ Belum',
                      color: executionItem.isChecked
                          ? PdfColors.green
                          : PdfColors.grey,
                    ),
                    _buildTableCell(
                      executionItem.notes.isNotEmpty
                          ? executionItem.notes
                          : '-',
                    ),
                  ],
                );
              }),
            ],
          ),

          pw.SizedBox(height: 20),

          // Notes section if exists
          if (execution.notes.isNotEmpty) ...[
            pw.Text(
              'Catatan Eksekusi',
              style: pw.TextStyle(
                fontSize: AppConstants.pdfBodyFontSize,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                execution.notes,
                style: const pw.TextStyle(
                  fontSize: AppConstants.pdfBodyFontSize,
                ),
              ),
            ),
            pw.SizedBox(height: 20),
          ],

          // Signature area
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildSignatureBox('Pelaksana'),
              _buildSignatureBox('Penyelia'),
            ],
          ),
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 20),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Dicetak pada: ${DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(DateTime.now())}',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
              pw.Text(
                'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildInfoRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 150,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: AppConstants.pdfBodyFontSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Text(
          ': ',
          style: const pw.TextStyle(fontSize: AppConstants.pdfBodyFontSize),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: const pw.TextStyle(fontSize: AppConstants.pdfBodyFontSize),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildTableHeader(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: AppConstants.pdfTableFontSize,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _buildTableCell(
    String text, {
    bool bold = false,
    String? subtitle,
    PdfColor? color,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            text,
            style: pw.TextStyle(
              fontSize: AppConstants.pdfTableFontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color,
            ),
          ),
          if (subtitle != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              subtitle,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ],
      ),
    );
  }

  static pw.Widget _buildSignatureBox(String title) {
    return pw.Container(
      width: 200,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: AppConstants.pdfBodyFontSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 60),
          pw.Container(height: 1, color: PdfColors.grey800),
          pw.SizedBox(height: 4),
          pw.Text(
            '(                                        )',
            style: const pw.TextStyle(fontSize: AppConstants.pdfBodyFontSize),
          ),
        ],
      ),
    );
  }
}
