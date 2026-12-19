import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import 'cash_payment_screen.dart';
import 'dashboard_screen.dart';
import 'reports_screen.dart';
import 'services_manage_screen.dart';
import 'staff_orders_screen.dart';

class StaffHome extends StatefulWidget {
  const StaffHome({super.key});

  @override
  State<StaffHome> createState() => _StaffHomeState();
}

class _StaffHomeState extends State<StaffHome> {
  int _index = 0;

  static const _titles = ['Dashboard', 'Orders', 'In-Store Cash', 'Services', 'Reports'];
  static const _icons = [
    Icons.dashboard_outlined,
    Icons.receipt_long_outlined,
    Icons.payments_outlined,
    Icons.print_outlined,
    Icons.bar_chart_outlined,
  ];

  void _go(int i) {
    setState(() => _index = i);
    Navigator.pop(context); // close drawer
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      drawer: Drawer(
        backgroundColor: kPrimary,
        child: SafeArea(
          child: Column(children: [
            const SizedBox(height: 24),
            const CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                child: Text('PE',
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold, color: kPrimary))),
            const SizedBox(height: 10),
            Text('Hello, ${user?.name ?? 'Staff'}',
                style: const TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            for (var i = 0; i < _titles.length; i++)
              ListTile(
                selected: i == _index,
                selectedTileColor: Colors.white24,
                leading: Icon(_icons[i], color: Colors.white),
                title: Text(_titles[i],
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                onTap: () => _go(i),
              ),
            const Spacer(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.white),
              title: const Text('Log Out',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onTap: () => context.read<AuthProvider>().logout(),
            ),
          ]),
        ),
      ),
      body: IndexedStack(index: _index, children: const [
        DashboardScreen(),
        StaffOrdersScreen(),
        CashPaymentScreen(),
        ServicesManageScreen(),
        ReportsScreen(),
      ]),
    );
  }
}
