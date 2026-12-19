import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/order_model.dart';
import '../services/firestore_service.dart';
import 'common.dart';

/// Current status -> (button label, next status).
const _steps = {
  OrderStatus.paid: ('Done Print', OrderStatus.readyForPickup),
  OrderStatus.queued: ('Done Print', OrderStatus.readyForPickup),
  OrderStatus.printing: ('Done Print', OrderStatus.readyForPickup),
  OrderStatus.readyForPickup: ('Done Pickup', OrderStatus.completed),
};

class NextStatusButton extends StatefulWidget {
  final OrderModel order;
  const NextStatusButton({super.key, required this.order});

  @override
  State<NextStatusButton> createState() => _NextStatusButtonState();
}

class _NextStatusButtonState extends State<NextStatusButton> {
  bool _loading = false;

  Future<void> _change(String status) async {
    setState(() => _loading = true);
    try {
      await FirestoreService().updateStatus(widget.order, status);
      if (mounted) showMsg(context, 'Status changed to $status');
    } catch (e) {
      if (mounted) showMsg(context, 'Update failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel order?'),
        content: Text('Order ${widget.order.code} will be cancelled. '
            'If the customer already paid, return the money.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('No')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Yes, cancel')),
        ],
      ),
    );
    if (yes == true && mounted) await _change(OrderStatus.cancelled);
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.order.status;
    if (status == OrderStatus.completed || status == OrderStatus.cancelled) {
      return const SizedBox.shrink();
    }
    final step = _steps[status];
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(children: [
        if (step != null) ...[
          PrimaryButton(
            label: step.$1,
            loading: _loading,
            onPressed: () => _change(step.$2),
          ),
          const SizedBox(height: 8),
        ],
        PrimaryButton(
          label: 'Cancel Order',
          color: kRed,
          outlined: true,
          onPressed: _loading ? null : _cancel,
        ),
      ]),
    );
  }
}