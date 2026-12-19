import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/order_model.dart';
import 'common.dart';
import 'next_status_button.dart';

class OrderCard extends StatelessWidget {
  final OrderModel order;
  final bool showCustomer;
  final VoidCallback onTap;
  const OrderCard(
      {super.key, required this.order, required this.onTap, this.showCustomer = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text('Order ${order.code}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
              StatusChip(order.status),
            ]),
            const SizedBox(height: 6),
            if (showCustomer)
              Text(order.customerName, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(order.serviceSummary, style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(peso(order.total),
                  style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
              Text(formatDate(order.createdAt),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ]),
            if (showCustomer)
              NextStatusButton(key: ValueKey(order.id), order: order),
          ]),
        ),
      ),
    );
  }
}