import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../models/order_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';
import 'staff_order_detail_screen.dart';

class StaffOrdersScreen extends StatefulWidget {
  const StaffOrdersScreen({super.key});

  @override
  State<StaffOrdersScreen> createState() => _StaffOrdersScreenState();
}

class _StaffOrdersScreenState extends State<StaffOrdersScreen> {
  String _query = '';
  String _filter = 'All';

  bool _match(OrderModel o) {
    final q = _query.toLowerCase();
    final okQuery = q.isEmpty ||
        o.code.toLowerCase().contains(q) ||
        o.customerName.toLowerCase().contains(q);
    final okFilter = switch (_filter) {
      'Unpaid' => o.paymentStatus != PaymentStatus.verified &&
          o.status != OrderStatus.cancelled,
      'Paid' => o.paymentStatus == PaymentStatus.verified,
      'Printing' => o.status == OrderStatus.queued || o.status == OrderStatus.printing,
      'Ready' => o.status == OrderStatus.readyForPickup,
      _ => true,
    };
    return okQuery && okFilter;
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Search order code or customer',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
          ),
        ),
      ),
      SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          children: [
            for (final f in ['All', 'Unpaid', 'Paid', 'Printing', 'Ready'])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                    label: Text(f),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f)),
              ),
          ],
        ),
      ),
      Expanded(
        child: StreamBuilder<List<OrderModel>>(
          stream: FirestoreService().allOrders(),
          builder: (context, snap) {
            if (snap.hasError) {
              return const EmptyState(
                  icon: Icons.error_outline, title: 'Could not load orders');
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final list = snap.data!.where(_match).toList();
            if (list.isEmpty) {
              return const EmptyState(
                  icon: Icons.receipt_long_outlined, title: 'No matching orders');
            }
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final o in list)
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
        ),
      ),
    ]);
  }
}
