import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';
import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'order_detail_screen.dart';
import 'orders_screen.dart';

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _index = 0;
  Stream<List<OrderModel>>? _ordersStream;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) {
      _ordersStream = FirestoreService().customerOrders(uid);
    }
  }

  void _showNotifications(BuildContext context, List<OrderModel> ready) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Notifications',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (ready.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(24), child: Text('No new notifications.')),
            for (final o in ready)
              ListTile(
                leading: const Icon(Icons.check_circle, color: kGreen),
                title: Text('Order ${o.code} is ready for pickup'),
                subtitle: const Text('Collect it at the shop.'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => OrderDetailScreen(orderId: o.id)));
                },
              ),
          ]),
        ),
      ),
    );
  }

  Widget _bell() {
    final stream = _ordersStream;
    if (stream == null) {
      return const IconButton(onPressed: null, icon: Icon(Icons.notifications_none));
    }
    return StreamBuilder<List<OrderModel>>(
      stream: stream,
      builder: (context, snap) {
        final ready = (snap.data ?? [])
            .where((o) => o.status == OrderStatus.readyForPickup)
            .toList();
        return IconButton(
          onPressed: () => _showNotifications(context, ready),
          icon: Badge(
            isLabelVisible: ready.isNotEmpty,
            label: Text('${ready.length}'),
            child: const Icon(Icons.notifications_none),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    const titles = ['Printing Services', 'My Orders', 'Profile'];
    return Scaffold(
      appBar: AppBar(
        leading: _bell(),
        title: Text(titles[_index]),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const CartScreen())),
            icon: Badge(
              isLabelVisible: cart.count > 0,
              label: Text('${cart.count}'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: const [
        CatalogScreen(),
        OrdersScreen(),
        _ProfileScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class _ProfileScreen extends StatelessWidget {
  const _ProfileScreen();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return ListView(padding: const EdgeInsets.all(24), children: [
      const CircleAvatar(
          radius: 44,
          backgroundColor: kPrimary,
          child: Icon(Icons.person, size: 48, color: Colors.white)),
      const SizedBox(height: 16),
      Center(
          child: Text(user?.name ?? '',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
      Center(child: Text(user?.email ?? '')),
      if ((user?.phone ?? '').isNotEmpty) Center(child: Text(user!.phone)),
      const SizedBox(height: 32),
      OutlinedButton.icon(
        onPressed: () async {
          final cart = context.read<CartProvider>();
          final auth = context.read<AuthProvider>();
          await auth.logout();
          cart.clear();
        },
        icon: const Icon(Icons.logout),
        label: const Text('Log Out'),
      ),
    ]);
  }
}