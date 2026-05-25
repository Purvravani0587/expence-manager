import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/gradient_button.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _fromDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _toDate = DateTime.now();
  bool _isExportingCsv = false;
  bool _isExportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate,
      firstDate: DateTime(2020),
      lastDate: _toDate,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(primary: AppTheme.primaryColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _fromDate = picked);
  }

  Future<void> _pickToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate,
      firstDate: _fromDate,
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(primary: AppTheme.primaryColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _toDate = picked);
  }

  List<TransactionModel> _getFiltered(TransactionProvider provider) {
    return provider.transactions.where((t) {
      final d = DateTime(t.date.year, t.date.month, t.date.day);
      final from = DateTime(_fromDate.year, _fromDate.month, _fromDate.day);
      final to = DateTime(_toDate.year, _toDate.month, _toDate.day);
      return !d.isBefore(from) && !d.isAfter(to);
    }).toList();
  }

  double _totalIncome(List<TransactionModel> list) =>
      list.where((t) => t.type == TransactionType.income).fold(0.0, (s, t) => s + t.amount);

  double _totalExpense(List<TransactionModel> list) =>
      list.where((t) => t.type == TransactionType.expense).fold(0.0, (s, t) => s + t.amount);

  // ── CSV Export ──────────────────────────────────────────────────────────────
  Future<void> _exportCSV(List<TransactionModel> transactions) async {
    setState(() => _isExportingCsv = true);
    try {
      final rows = [
        ['Date', 'Title', 'Type', 'Category', 'Amount', 'Note'],
        ...transactions.map((t) => [
              DateFormatter.format(t.date),
              t.title,
              t.type == TransactionType.income ? 'Income' : 'Expense',
              t.category,
              t.amount.toStringAsFixed(2),
              t.note ?? '',
            ]),
      ];
      final csv = const ListToCsvConverter().convert(rows);
      final dir = await getTemporaryDirectory();
      final fileName =
          'expense_report_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(csv);
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Expense Report CSV',
        text: 'Report: ${DateFormatter.format(_fromDate)} – ${DateFormatter.format(_toDate)}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('CSV export failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isExportingCsv = false);
    }
  }

  // ── PDF Export ──────────────────────────────────────────────────────────────
  Future<void> _exportPDF(List<TransactionModel> transactions) async {
    setState(() => _isExportingPdf = true);
    try {
      final pdf = pw.Document();
      final income = _totalIncome(transactions);
      final expense = _totalExpense(transactions);
      final savings = income - expense;

      // Group by category for summary
      final Map<String, double> byCategory = {};
      for (final t in transactions.where((t) => t.type == TransactionType.expense)) {
        byCategory[t.category] = (byCategory[t.category] ?? 0) + t.amount;
      }
      final sortedCategories = byCategory.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) => _buildPdfHeader(),
          footer: (context) => _buildPdfFooter(context),
          build: (context) => [
            _buildPdfSummarySection(income, expense, savings, transactions.length),
            pw.SizedBox(height: 20),
            if (sortedCategories.isNotEmpty) ...[
              _buildPdfCategorySection(sortedCategories, expense),
              pw.SizedBox(height: 20),
            ],
            _buildPdfTransactionTable(transactions),
          ],
        ),
      );

      // Preview + share via printing package
      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename:
            'ExpenseIQ_Report_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isExportingPdf = false);
    }
  }

  pw.Widget _buildPdfHeader() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.indigo, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                AppConstants.appName,
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.indigo,
                ),
              ),
              pw.Text(
                'Financial Report',
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                '${DateFormatter.format(_fromDate)} – ${DateFormatter.format(_toDate)}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
              pw.Text(
                'Generated: ${DateFormatter.format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPdfFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${AppConstants.appName} — Offline Expense Manager',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPdfSummarySection(
      double income, double expense, double savings, int count) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Summary',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.indigo,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          children: [
            _pdfSummaryCard('Total Income', CurrencyFormatter.format(income),
                PdfColors.green700),
            pw.SizedBox(width: 12),
            _pdfSummaryCard('Total Expense', CurrencyFormatter.format(expense),
                PdfColors.red700),
            pw.SizedBox(width: 12),
            _pdfSummaryCard(
              savings >= 0 ? 'Net Savings' : 'Deficit',
              CurrencyFormatter.format(savings.abs()),
              savings >= 0 ? PdfColors.teal700 : PdfColors.orange700,
            ),
            pw.SizedBox(width: 12),
            _pdfSummaryCard('Transactions', '$count', PdfColors.indigo),
          ],
        ),
      ],
    );
  }

  pw.Widget _pdfSummaryCard(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          border: pw.Border.all(color: color, width: 0.5),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 11, fontWeight: pw.FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildPdfCategorySection(
      List<MapEntry<String, double>> categories, double totalExpense) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Expense by Category',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.indigo,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(3),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(2),
            3: const pw.FlexColumnWidth(3),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.indigo),
              children: [
                _pdfTableCell('Category', isHeader: true),
                _pdfTableCell('Amount', isHeader: true),
                _pdfTableCell('% of Total', isHeader: true),
                _pdfTableCell('Bar', isHeader: true),
              ],
            ),
            // Rows
            ...categories.map((e) {
              final pct = totalExpense > 0 ? e.value / totalExpense * 100 : 0.0;
              final barWidth = (pct / 100 * 80).clamp(1.0, 80.0);
              return pw.TableRow(
                children: [
                  _pdfTableCell(e.key),
                  _pdfTableCell(CurrencyFormatter.format(e.value)),
                  _pdfTableCell('${pct.toStringAsFixed(1)}%'),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6, vertical: 6),
                    child: pw.Stack(
                      children: [
                        pw.Container(
                          height: 8,
                          width: 80,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius:
                                const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                        ),
                        pw.Container(
                          height: 8,
                          width: barWidth,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.indigo,
                            borderRadius:
                                const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildPdfTransactionTable(List<TransactionModel> transactions) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Transaction Details (${transactions.length})',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.indigo,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(2),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FlexColumnWidth(2),
            3: const pw.FlexColumnWidth(2),
            4: const pw.FlexColumnWidth(2),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.indigo),
              children: [
                _pdfTableCell('Date', isHeader: true),
                _pdfTableCell('Title', isHeader: true),
                _pdfTableCell('Category', isHeader: true),
                _pdfTableCell('Type', isHeader: true),
                _pdfTableCell('Amount', isHeader: true),
              ],
            ),
            ...transactions.asMap().entries.map((entry) {
              final i = entry.key;
              final t = entry.value;
              final isIncome = t.type == TransactionType.income;
              final bg = i.isEven ? PdfColors.white : PdfColors.grey50;
              return pw.TableRow(
                decoration: pw.BoxDecoration(color: bg),
                children: [
                  _pdfTableCell(DateFormatter.format(t.date)),
                  _pdfTableCell(t.title),
                  _pdfTableCell(t.category),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6, vertical: 5),
                    child: pw.Text(
                      isIncome ? 'Income' : 'Expense',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: isIncome ? PdfColors.green700 : PdfColors.red700,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6, vertical: 5),
                    child: pw.Text(
                      '${isIncome ? '+' : '-'}${CurrencyFormatter.format(t.amount)}',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: isIncome ? PdfColors.green700 : PdfColors.red700,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }

  pw.Widget _pdfTableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 9 : 8,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.white : PdfColors.grey800,
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Reports'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: isDark ? Colors.white38 : Colors.black38,
          tabs: const [
            Tab(icon: Icon(Icons.picture_as_pdf_rounded), text: 'PDF'),
            Tab(icon: Icon(Icons.table_chart_rounded), text: 'CSV'),
          ],
        ),
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, _) {
          final filtered = _getFiltered(provider);
          final income = _totalIncome(filtered);
          final expense = _totalExpense(filtered);

          return TabBarView(
            controller: _tabController,
            children: [
              // ── PDF Tab ──
              _ReportTab(
                fromDate: _fromDate,
                toDate: _toDate,
                onPickFrom: _pickFromDate,
                onPickTo: _pickToDate,
                filtered: filtered,
                income: income,
                expense: expense,
                isDark: isDark,
                exportLabel: 'Export as PDF',
                exportIcon: Icons.picture_as_pdf_rounded,
                exportGradient: const LinearGradient(
                  colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
                ),
                isLoading: _isExportingPdf,
                onExport: filtered.isEmpty
                    ? () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('No transactions in selected range')),
                        )
                    : () => _exportPDF(filtered),
              ),
              // ── CSV Tab ──
              _ReportTab(
                fromDate: _fromDate,
                toDate: _toDate,
                onPickFrom: _pickFromDate,
                onPickTo: _pickToDate,
                filtered: filtered,
                income: income,
                expense: expense,
                isDark: isDark,
                exportLabel: 'Export as CSV',
                exportIcon: Icons.table_chart_rounded,
                exportGradient: const LinearGradient(
                  colors: [Color(0xFF43A047), Color(0xFF1B5E20)],
                ),
                isLoading: _isExportingCsv,
                onExport: filtered.isEmpty
                    ? () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('No transactions in selected range')),
                        )
                    : () => _exportCSV(filtered),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Shared Report Tab Widget ─────────────────────────────────────────────────
class _ReportTab extends StatelessWidget {
  final DateTime fromDate;
  final DateTime toDate;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final List<TransactionModel> filtered;
  final double income;
  final double expense;
  final bool isDark;
  final String exportLabel;
  final IconData exportIcon;
  final Gradient exportGradient;
  final bool isLoading;
  final VoidCallback onExport;

  const _ReportTab({
    required this.fromDate,
    required this.toDate,
    required this.onPickFrom,
    required this.onPickTo,
    required this.filtered,
    required this.income,
    required this.expense,
    required this.isDark,
    required this.exportLabel,
    required this.exportIcon,
    required this.exportGradient,
    required this.isLoading,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final savings = income - expense;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Date range
        Text(
          'Date Range',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white54 : Colors.black54,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _DateButton(
                  label: 'From', date: fromDate, onTap: onPickFrom, isDark: isDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DateButton(
                  label: 'To', date: toDate, onTap: onPickTo, isDark: isDark),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Summary card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _SummaryRow(
                label: 'Transactions',
                value: '${filtered.length}',
                isDark: isDark,
              ),
              const Divider(height: 20),
              _SummaryRow(
                label: 'Total Income',
                value: CurrencyFormatter.format(income),
                color: AppTheme.incomeColor,
                isDark: isDark,
              ),
              const SizedBox(height: 8),
              _SummaryRow(
                label: 'Total Expense',
                value: CurrencyFormatter.format(expense),
                color: AppTheme.expenseColor,
                isDark: isDark,
              ),
              const Divider(height: 20),
              _SummaryRow(
                label: 'Net Savings',
                value: CurrencyFormatter.format(savings),
                color: savings >= 0 ? AppTheme.incomeColor : AppTheme.expenseColor,
                isDark: isDark,
                isBold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Export button
        GradientButton(
          label: exportLabel,
          onPressed: onExport,
          isLoading: isLoading,
          gradient: exportGradient,
          icon: Icon(exportIcon, color: Colors.white, size: 18),
        ),
        const SizedBox(height: 20),

        // Preview
        if (filtered.isNotEmpty) ...[
          Text(
            'Preview (${filtered.length} transactions)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white54 : Colors.black54,
            ),
          ),
          const SizedBox(height: 10),
          ...filtered.take(10).map(
                (t) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            Text(
                              '${t.category} • ${DateFormatter.format(t.date)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${t.type == TransactionType.income ? '+' : '-'}${CurrencyFormatter.format(t.amount)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.type == TransactionType.income
                              ? AppTheme.incomeColor
                              : AppTheme.expenseColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          if (filtered.length > 10)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+ ${filtered.length - 10} more in export',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 40),
      ],
    );
  }
}

// ── Helper Widgets ────────────────────────────────────────────────────────────
class _DateButton extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;
  final bool isDark;

  const _DateButton({
    required this.label,
    required this.date,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white38 : Colors.black38,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormatter.format(date),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  final bool isDark;
  final bool isBold;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.isDark,
    this.color,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white54 : Colors.black54,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: color ?? (isDark ? Colors.white : Colors.black87),
          ),
        ),
      ],
    );
  }
}
