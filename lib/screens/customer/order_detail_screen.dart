import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common.dart';

class OrderDetailScreen extends StatelessWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrderModel?>(
      stream: FirestoreService().orderStream(orderId),
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
              appBar: AppBar(title: const Text('Order')),
              body: const EmptyState(
                  icon: Icons.error_outline, title: 'Could not load order'));
        }
        if (snap.connectionState == ConnectionState.waiting) {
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
        return Scaffold(
          appBar: AppBar(title: Text('Order ${o.code}')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              StatusChip(o.status),
              Text(formatDate(o.createdAt), style: const TextStyle(fontSize: 12)),
            ]),
            const SizedBox(height: 14),
            if (o.status == OrderStatus.readyForPickup)
              const InfoBanner('Your order is ready! Please collect it at the shop.',
                  color: kGreen, icon: Icons.check_circle_outline),
            if (o.status == OrderStatus.cancelled)
              InfoBanner(
                  o.note.isEmpty ? 'This order was cancelled.' : 'Cancelled: ${o.note}',
                  color: kRed,
                  icon: Icons.cancel_outlined),
            const SizedBox(height: 12),
            _Timeline(status: o.status),
            const SizedBox(height: 16),
            const Text('Items', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            for (final it in o.items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(it['serviceName'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${it['paperSize']} • ${it['colorMode']} • ${it['sides']}',
                        style: const TextStyle(fontSize: 12)),
                    Text(
                        '${it['pages']} page(s) x ${it['copies']} copies • Range: ${it['pageRange']}',
                        style: const TextStyle(fontSize: 12)),
                    if ((it['fileName'] ?? '').toString().isNotEmpty)
                      Text('File: ${it['fileName']}', style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(peso((it['subtotal'] ?? 0) as num),
                        style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(peso(o.total),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 18, color: kGreen)),
            ]),
            const SizedBox(height: 4),
            Text('Payment: ${o.paymentMethod.toUpperCase()} • ${o.paymentStatus.replaceAll('_', ' ')}'),
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFFE4F3E5),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  Text('Pickup Information',
                      style: TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
                  SizedBox(height: 6),
                  Text('Collect your order at the shop. Delivery is not offered.'),
                  Text(AppConfig.shopAddress),
                  Text(AppConfig.shopHours),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _Timeline extends StatelessWidget {
  final String status;
  const _Timeline({required this.status});

  @override
  Widget build(BuildContext context) {
    final steps = OrderStatus.timeline;
    final current = steps.indexOf(status);
    return Column(children: [
      for (var i = 0; i < steps.length; i++)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= current ? kPrimary : Colors.white,
                  border: Border.all(color: i <= current ? kPrimary : Colors.grey.shade400, width: 2),
                ),
                child: i <= current
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              if (i < steps.length - 1)
                Expanded(
                    child: Container(
                        width: 2, color: i < current ? kPrimary : Colors.grey.shade300)),
            ]),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text(steps[i],
                  style: TextStyle(
                      fontWeight: i == current ? FontWeight.bold : FontWeight.normal,
                      color: i <= current ? Colors.black : Colors.grey)),
            ),
          ]),
        ),
    ]);
  }
}