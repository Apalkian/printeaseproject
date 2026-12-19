import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';
import 'staff_order_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<OrderModel>>(
      stream: FirestoreService().allOrders(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(icon: Icons.error_outline, title: 'Could not load orders');
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final orders = snap.data!;
        final now = DateTime.now();
        int count(bool Function(OrderModel) f) => orders.where(f).length;
        final pending = count((o) => o.status == OrderStatus.pendingVerification);
        final queue = count(
            (o) => o.status == OrderStatus.queued || o.status == OrderStatus.printing);
        final ready = count((o) => o.status == OrderStatus.readyForPickup);
        final doneToday = count((o) =>
            o.status == OrderStatus.completed &&
            o.updatedAt.year == now.year &&
            o.updatedAt.month == now.month &&
            o.updatedAt.day == now.day);

        final byStatus = <String, int>{
          for (final s in OrderStatus.timeline) s: count((o) => o.status == s),
        };
        final maxV = byStatus.values.fold<int>(1, (a, b) => b > a ? b : a);

        return ListView(padding: const EdgeInsets.all(16), children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.8,
            children: [
              _Metric('Pending Verification', pending, kOrange),
              _Metric('In Queue', queue, kPrimary),
              _Metric('Ready for Pickup', ready, kGreen),
              _Metric('Completed Today', doneToday, Colors.grey.shade700),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Orders by status',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                for (final e in byStatus.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      SizedBox(
                          width: 130,
                          child: Text(e.key, style: const TextStyle(fontSize: 12))),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: e.value / maxV,
                          minHeight: 12,
                          borderRadius: BorderRadius.circular(6),
                          color: statusColor(e.key),
                          backgroundColor: Colors.grey.shade200,
                        ),
                      ),
                      SizedBox(
                          width: 30,
                          child: Text('${e.value}', textAlign: TextAlign.right)),
                    ]),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Recent Orders',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (orders.isEmpty) const Text('No orders yet.'),
          for (final o in orders.take(5))
            OrderCard(
              order: o,
              showCustomer: true,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => StaffOrderDetailScreen(orderId: o.id))),
            ),
        ]);
      },
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _Metric(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          const Spacer(),
          Text('$value',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
        ]),
      ),
    );
  }
}
