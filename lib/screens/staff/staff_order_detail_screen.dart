import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/common.dart';
import '../../widgets/next_status_button.dart';

class StaffOrderDetailScreen extends StatefulWidget {
  final String orderId;
  const StaffOrderDetailScreen({super.key, required this.orderId});

  @override
  State<StaffOrderDetailScreen> createState() => _StaffOrderDetailScreenState();
}

class _StaffOrderDetailScreenState extends State<StaffOrderDetailScreen> {
  final _db = FirestoreService();
  final _storage = StorageService();
  bool _busy = false;

  Future<void> _openFile(String path) async {
    try {
      final url = await _storage.downloadUrl(path);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) showMsg(context, 'Could not open file: $e', error: true);
    }
  }

  Future<void> _run(Future<void> Function() action, String okMsg) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showMsg(context, okMsg);
    } catch (e) {
      if (mounted) showMsg(context, e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject(OrderModel o) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reject payment'),
        content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(labelText: 'Reason (shown to customer)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: const Text('Reject')),
        ],
      ),
    );
    if (reason == null) return;
    await _run(() => _db.rejectPayment(o, reason.isEmpty ? 'Payment not verified.' : reason),
        'Payment rejected');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrderModel?>(
      stream: _db.orderStream(widget.orderId),
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
              appBar: AppBar(title: const Text('Order')),
              body: const Center(child: CircularProgressIndicator()));
        }
        final o = snap.data;
        if (o == null) {
          return Scaffold(
              appBar: AppBar(title: const Text('Order')),
              body: const EmptyState(icon: Icons.search_off, title: 'Order not found'));
        }
        final verified = o.paymentStatus == PaymentStatus.verified;
        final canReview = !verified &&
            o.status != OrderStatus.cancelled &&
            o.paymentMethod == PaymentMethod.gcash;

        return Scaffold(
          appBar: AppBar(title: Text('Order ${o.code}')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text('Customer: ${o.customerName}',
                            style: const TextStyle(fontWeight: FontWeight.bold))),
                    StatusChip(o.status),
                  ]),
                  const SizedBox(height: 4),
                  Text(formatDate(o.createdAt), style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('Total: ${peso(o.total)}',
                      style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            const Text('Items', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (final it in o.items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(it['serviceName'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${it['paperSize']} • ${it['colorMode']} • ${it['sides']} • ${it['paperType']}',
                        style: const TextStyle(fontSize: 12)),
                    Text(
                        '${it['pages']} page(s) x ${it['copies']} copies • Range: ${it['pageRange']}',
                        style: const TextStyle(fontSize: 12)),
                    if ((it['filePath'] ?? '').toString().isNotEmpty)
                      TextButton.icon(
                        onPressed: () => _openFile(it['filePath']),
                        icon: const Icon(Icons.attach_file),
                        label: Text(it['fileName'] ?? 'Open file',
                            overflow: TextOverflow.ellipsis),
                      )
                    else
                      const Text('No file (customer brings the original).',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            const Text('Payment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Method: ${o.paymentMethod.toUpperCase()}'),
                  Text('Payment status: ${o.paymentStatus.replaceAll('_', ' ')}'),
                  if (o.paymentRef.isNotEmpty) Text('Reference no.: ${o.paymentRef}'),
                  if (o.cashReceived > 0) Text('Cash received: ${peso(o.cashReceived)}'),
                  if (o.proofPath.isNotEmpty)
                    TextButton.icon(
                        onPressed: () => _openFile(o.proofPath),
                        icon: const Icon(Icons.image_outlined),
                        label: const Text('View proof of payment')),
                ]),
              ),
            ),
            if (canReview) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: PrimaryButton(
                        label: 'Verify Payment',
                        color: kGreen,
                        loading: _busy,
                        onPressed: () => _run(() => _db.verifyPayment(o), 'Payment verified'))),
                const SizedBox(width: 10),
                Expanded(
                    child: PrimaryButton(
                        label: 'Reject',
                        color: kRed,
                        outlined: true,
                        onPressed: _busy ? null : () => _reject(o))),
              ]),
            ],
            if (!verified && o.status != OrderStatus.cancelled) ...[
              const SizedBox(height: 12),
              const InfoBanner(
                  'Confirm the payment first. The order will then be queued for printing.'),
            ],
            NextStatusButton(key: ValueKey(o.id), order: o),
          ]),
        );
      },
    );
  }
}