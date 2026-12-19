import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _db = FirestoreService();
  Stream<List<OrderModel>>? _stream;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) _stream = _db.customerOrders(uid);
  }

  bool _match(OrderModel o) {
    switch (_filter) {
      case 'Active':
        return OrderStatus.active.contains(o.status);
      case 'Ready':
        return o.status == OrderStatus.readyForPickup;
      case 'Done':
        return o.status == OrderStatus.completed || o.status == OrderStatus.cancelled;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stream = _stream;
    if (stream == null) return const SizedBox.shrink();
    return Column(children: [
      SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          children: [
            for (final f in ['All', 'Active', 'Ready', 'Done'])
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
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return const EmptyState(
                  icon: Icons.error_outline, title: 'Could not load orders');
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final list = snap.data!.where(_match).toList();
            if (list.isEmpty) {
              return const EmptyState(
                  icon: Icons.receipt_long_outlined, title: 'No orders yet');
            }
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final o in list)
                OrderCard(
                  order: o,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => OrderDetailScreen(orderId: o.id))),
                ),
            ]);
          },
        ),
      ),
    ]);
  }
}