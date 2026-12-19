import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common.dart';

/// Staff records cash received at the counter while the customer is present.
class CashPaymentScreen extends StatefulWidget {
  const CashPaymentScreen({super.key});

  @override
  State<CashPaymentScreen> createState() => _CashPaymentScreenState();
}

class _CashPaymentScreenState extends State<CashPaymentScreen> {
  final _stream = FirestoreService().allOrders();
  String _query = '';

  Future<void> _pay(OrderModel o) async {
    final change = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      builder: (_) => _PaySheet(order: o),
    );
    if (change == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Payment recorded'),
        content: Text(
            'Change: ${peso(change)}\n\nOrder ${o.code} is now Queued for Printing.'),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: TextField(
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Search customer or order code',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
          ),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<OrderModel>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return const EmptyState(
                  icon: Icons.error_outline, title: 'Could not load orders');
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = snap.data!
                .where((o) =>
                    o.paymentStatus != PaymentStatus.verified &&
                    o.status != OrderStatus.cancelled &&
                    (o.customerName.toLowerCase().contains(_query) ||
                        o.code.toLowerCase().contains(_query)))
                .toList();
            if (list.isEmpty) {
              return const EmptyState(
                  icon: Icons.payments_outlined,
                  title: 'No unpaid orders',
                  subtitle: 'Orders waiting for payment will appear here.');
            }
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final o in list)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    onTap: () => _pay(o),
                    title: Text(o.customerName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${o.code} • ${o.serviceSummary}'),
                    trailing: Text(peso(o.total),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: kGreen)),
                  ),
                ),
            ]);
          },
        ),
      ),
    ]);
  }
}

/// Bottom sheet for one order. Returns the change when payment is saved.
class _PaySheet extends StatefulWidget {
  final OrderModel order;
  const _PaySheet({required this.order});

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  final _received = TextEditingController();
  bool _busy = false;
  String? _error;

  double get _amount => double.tryParse(_received.text) ?? 0;

  @override
  void dispose() {
    _received.dispose();
    super.dispose();
  }

  void _setAmount(double v) {
    setState(() {
      _received.text = v.toStringAsFixed(2);
      _error = null;
    });
  }

  Future<void> _confirm() async {
    final amount = _amount;
    final total = widget.order.total;
    if (amount < total) {
      setState(() => _error = 'Amount received is less than the amount due.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirestoreService().recordCash(widget.order, amount);
      if (mounted) Navigator.pop(context, amount - total);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final change = _amount > o.total ? _amount - o.total : 0.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(o.customerName,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold))),
          IconButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.close)),
        ]),
        Text('${o.code} • ${o.serviceSummary}'),
        const SizedBox(height: 12),
        Text('Amount due: ${peso(o.total)}',
            style: const TextStyle(
                fontSize: 24, fontWeight: FontWeight.bold, color: kGreen)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ActionChip(
              label: const Text('Exact'),
              onPressed: _busy ? null : () => _setAmount(o.total)),
          for (final v in const [50.0, 100.0, 200.0, 500.0, 1000.0])
            if (v > o.total)
              ActionChip(
                  label: Text('₱${v.toInt()}'),
                  onPressed: _busy ? null : () => _setAmount(v)),
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: _received,
          enabled: !_busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() => _error = null),
          decoration: InputDecoration(
              labelText: 'Cash received',
              prefixText: '₱ ',
              errorText: _error,
              errorMaxLines: 3),
        ),
        const SizedBox(height: 10),
        Text('Change: ${peso(change)}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Accept cash only while the customer is at the shop.',
            style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 14),
        PrimaryButton(
            label: 'Confirm Payment',
            color: kGreen,
            loading: _busy,
            onPressed: _confirm),
      ]),
    );
  }
}