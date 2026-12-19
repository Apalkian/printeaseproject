import 'dart:io';

import 'package:excel/excel.dart' as xl;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';
import 'staff_order_detail_screen.dart';

/// Computed numbers for the selected date range.
class _Report {
  final List<OrderModel> inRange;
  final List<OrderModel> sales; // verified + not cancelled
  final List<OrderModel> completed;
  final List<OrderModel> unpaid;
  final double totalSales;
  final Map<String, double> byService;

  _Report._(this.inRange, this.sales, this.completed, this.unpaid,
      this.totalSales, this.byService);

  factory _Report.from(List<OrderModel> inRange) {
    final sales = inRange
        .where((o) =>
            o.paymentStatus == PaymentStatus.verified &&
            o.status != OrderStatus.cancelled)
        .toList();
    final completed =
        sales.where((o) => o.status == OrderStatus.completed).toList();
    final unpaid = inRange
        .where((o) =>
            o.paymentStatus != PaymentStatus.verified &&
            o.status != OrderStatus.cancelled)
        .toList();
    final total = sales.fold<double>(0, (s, o) => s + o.total);

    final byService = <String, double>{};
    for (final o in sales) {
      for (final it in o.items) {
        final n = (it['serviceName'] ?? 'Other').toString();
        byService[n] =
            (byService[n] ?? 0) + ((it['subtotal'] ?? 0) as num).toDouble();
      }
    }
    return _Report._(inRange, sales, completed, unpaid, total, byService);
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late DateTimeRange _range;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _range = DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
  }

  String get _rangeLabel =>
      '${_range.start.month}/${_range.start.day}/${_range.start.year} – '
      '${_range.end.month}/${_range.end.day}/${_range.end.year}';

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _range,
    );
    if (r != null) setState(() => _range = r);
  }

  bool _inRange(OrderModel o) {
    final end =
        DateTime(_range.end.year, _range.end.month, _range.end.day, 23, 59, 59);
    return !o.createdAt.isBefore(_range.start) && !o.createdAt.isAfter(end);
  }

  // ---------------------------------------------------------------- Export

  /// Centered export menu.
  void _showExportDialog(_Report r) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Export report',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.table_chart_outlined, color: kGreen),
                title: const Text('Excel (.xlsx)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _exportExcel(r);
                },
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined, color: kRed),
                title: const Text('PDF (.pdf)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _exportPdf(r);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy, color: kPrimary),
                title: const Text('Copy as CSV'),
                onTap: () {
                  Navigator.pop(ctx);
                  _copyCsv(r);
                },
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fileStamp() => DateFormat('yyyyMMdd').format(DateTime.now());

  String _csv(_Report r) {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final b = StringBuffer('Order,Customer,Date,Method,Services,Total,Status\n');
    for (final o in r.sales) {
      b.writeln([
        o.code,
        q(o.customerName),
        o.createdAt.toIso8601String(),
        o.paymentMethod,
        q(o.serviceSummary),
        o.total.toStringAsFixed(2),
        q(o.status),
      ].join(','));
    }
    return b.toString();
  }

  Future<void> _copyCsv(_Report r) async {
    await Clipboard.setData(ClipboardData(text: _csv(r)));
    if (mounted) showMsg(context, 'Report copied as CSV');
  }

  Future<void> _exportExcel(_Report r) async {
    try {
      final book = xl.Excel.createExcel();
      book.rename('Sheet1', 'Summary');
      final summary = book['Summary'];
      summary.appendRow([xl.TextCellValue('PrintEase Sales Report')]);
      summary.appendRow([xl.TextCellValue('Period'), xl.TextCellValue(_rangeLabel)]);
      summary.appendRow([]);
      summary.appendRow([
        xl.TextCellValue('Total Sales (PHP)'),
        xl.DoubleCellValue(r.totalSales),
      ]);
      summary.appendRow([
        xl.TextCellValue('Completed Orders'),
        xl.IntCellValue(r.completed.length),
      ]);
      summary.appendRow([
        xl.TextCellValue('Paid Orders'),
        xl.IntCellValue(r.sales.length),
      ]);
      summary.appendRow([
        xl.TextCellValue('Unpaid / Pending'),
        xl.IntCellValue(r.unpaid.length),
      ]);
      summary.appendRow([]);
      summary.appendRow([
        xl.TextCellValue('Service'),
        xl.TextCellValue('Sales (PHP)'),
      ]);
      for (final e in r.byService.entries) {
        summary.appendRow([xl.TextCellValue(e.key), xl.DoubleCellValue(e.value)]);
      }

      final orders = book['Orders'];
      orders.appendRow([
        for (final h in [
          'Order', 'Customer', 'Date', 'Method', 'Services', 'Total (PHP)', 'Status'
        ])
          xl.TextCellValue(h),
      ]);
      for (final o in r.sales) {
        orders.appendRow([
          xl.TextCellValue(o.code),
          xl.TextCellValue(o.customerName),
          xl.TextCellValue(formatDate(o.createdAt)),
          xl.TextCellValue(o.paymentMethod.toUpperCase()),
          xl.TextCellValue(o.serviceSummary),
          xl.DoubleCellValue(o.total),
          xl.TextCellValue(o.status),
        ]);
      }

      final bytes = book.encode();
      if (bytes == null) throw Exception('Could not build the Excel file.');
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/PrintEase_Report_${_fileStamp()}.xlsx';
      await File(path).writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(path)],
        text: 'PrintEase sales report ($_rangeLabel)',
      ));
    } catch (e) {
      if (mounted) showMsg(context, 'Excel export failed: $e', error: true);
    }
  }

  Future<void> _exportPdf(_Report r) async {
    try {
      final doc = pw.Document();
      final money = NumberFormat('#,##0.00');
      String php(num v) => 'PHP ${money.format(v)}'; // PDF font has no peso sign

      doc.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => [
          pw.Text('PrintEase Sales Report',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('Period: $_rangeLabel'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Summary', 'Value'],
            data: [
              ['Total Sales', php(r.totalSales)],
              ['Completed Orders', '${r.completed.length}'],
              ['Paid Orders', '${r.sales.length}'],
              ['Unpaid / Pending', '${r.unpaid.length}'],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Sales by service',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Service', 'Sales'],
            data: [
              for (final e in r.byService.entries) [e.key, php(e.value)],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Paid orders',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Order', 'Customer', 'Date', 'Method', 'Total', 'Status'],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            data: [
              for (final o in r.sales)
                [
                  o.code,
                  o.customerName,
                  DateFormat('MMM d, y').format(o.createdAt),
                  o.paymentMethod.toUpperCase(),
                  php(o.total),
                  o.status,
                ],
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Text('Unpaid and cancelled orders are not counted as sales.',
              style: const pw.TextStyle(fontSize: 9)),
        ],
      ));

      await Printing.sharePdf(
        bytes: await doc.save(),
        filename: 'PrintEase_Report_${_fileStamp()}.pdf',
      );
    } catch (e) {
      if (mounted) showMsg(context, 'PDF export failed: $e', error: true);
    }
  }

  // ------------------------------------------------------------- Drill-down

  void _openOrders(String title, List<OrderModel> orders) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => _ReportOrdersScreen(title: title, orders: orders)),
    );
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<OrderModel>>(
      stream: FirestoreService().allOrders(),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final r = _Report.from(snap.data!.where(_inRange).toList());
        final maxV = r.byService.values.fold<double>(1, (a, b) => b > a ? b : a);

        return ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickRange,
                icon: const Icon(Icons.date_range),
                label: Text(_rangeLabel),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton.icon(
              onPressed: () => _showExportDialog(r),
              icon: const Icon(Icons.file_download_outlined),
              label: const Text('Export'),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: _Tile('Total Sales', peso(r.totalSales), kGreen,
                    onTap: () => _openOrders('Total Sales', r.sales))),
            const SizedBox(width: 10),
            Expanded(
                child: _Tile('Completed Orders', '${r.completed.length}', kPrimary,
                    onTap: () => _openOrders('Completed Orders', r.completed))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: _Tile('Paid Orders', '${r.sales.length}', kPrimary,
                    onTap: () => _openOrders('Paid Orders', r.sales))),
            const SizedBox(width: 10),
            Expanded(
                child: _Tile('Unpaid / Pending', '${r.unpaid.length}', kOrange,
                    onTap: () => _openOrders('Unpaid / Pending', r.unpaid))),
          ]),
          const SizedBox(height: 20),
          const Text('Sales by service',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (r.byService.isEmpty) const Text('No verified sales in this range.'),
          for (final e in r.byService.entries)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _openOrders(
                e.key,
                r.sales
                    .where((o) => o.items
                        .any((it) => (it['serviceName'] ?? 'Other').toString() == e.key))
                    .toList(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  SizedBox(
                      width: 110,
                      child: Text(e.key, overflow: TextOverflow.ellipsis)),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: e.value / maxV,
                      minHeight: 14,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(peso(e.value), style: const TextStyle(fontSize: 12)),
                ]),
              ),
            ),
          const SizedBox(height: 12),
          const Text(
              'Unpaid and cancelled orders are not counted as sales. Tap a card or a service to see its orders.',
              style: TextStyle(fontSize: 12, color: Colors.grey)),
        ]);
      },
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;
  const _Tile(this.label, this.value, this.color, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(label,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700))),
              Icon(Icons.chevron_right, size: 18, color: Colors.grey.shade600),
            ]),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ]),
        ),
      ),
    );
  }
}

/// Lists the orders behind a card or service.
class _ReportOrdersScreen extends StatelessWidget {
  final String title;
  final List<OrderModel> orders;
  const _ReportOrdersScreen({required this.title, required this.orders});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: orders.isEmpty
          ? const EmptyState(
              icon: Icons.receipt_long_outlined, title: 'No orders in this range')
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final o in orders)
                OrderCard(
                  order: o,
                  showCustomer: true,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => StaffOrderDetailScreen(orderId: o.id))),
                ),
            ]),
    );
  }
}