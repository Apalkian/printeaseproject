import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/cart_item.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/common.dart';
import 'payment_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('My Cart')),
      body: cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              subtitle: 'Browse services and add a print job.',
              action: PrimaryButton(
                  label: 'Browse Services',
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
            )
          : Column(children: [
              Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  for (final item in cart.items) _CartTile(item: item),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: cart.clear,
                      icon: const Icon(Icons.delete_outline, color: kRed),
                      label: const Text('Clear All', style: TextStyle(color: kRed)),
                    ),
                  ),
                ]),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                    color: Color(0xFFE4F3E5),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
                child: SafeArea(
                  top: false,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Total items'),
                      Text('${cart.count}'),
                    ]),
                    const SizedBox(height: 4),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Estimated total',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(peso(cart.total),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18, color: kGreen)),
                    ]),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'Proceed to Checkout',
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const PaymentScreen())),
                    ),
                  ]),
                ),
              ),
            ]),
    );
  }
}

class _CartTile extends StatelessWidget {
  final CartItem item;
  const _CartTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(item.service.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            IconButton(
                onPressed: () => cart.remove(item),
                icon: const Icon(Icons.delete_outline, color: kRed)),
          ]),
          Text('${item.paperSize} • ${item.colorMode} • ${item.sides}',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
          Text('${item.pages} page(s) • Range: ${item.pageRange}',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
          if (item.file != null)
            Text('File: ${item.file!.name}',
                style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
          Row(children: [
            const Text('Copies:'),
            IconButton(
                onPressed: () => cart.changeCopies(item, -1),
                icon: const Icon(Icons.remove_circle_outline)),
            Text('${item.copies}', style: const TextStyle(fontWeight: FontWeight.bold)),
            IconButton(
                onPressed: () => cart.changeCopies(item, 1),
                icon: const Icon(Icons.add_circle_outline)),
            const Spacer(),
            Text(peso(item.subtotal),
                style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
          ]),
        ]),
      ),
    );
  }
}
