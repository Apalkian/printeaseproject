import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/common.dart';
import 'order_detail_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _db = FirestoreService();
  final _storage = StorageService();
  final _ref = TextEditingController();
  String _method = PaymentMethod.gcash;
  bool _atShop = false;
  PlatformFile? _proof;
  bool _loading = false;

  @override
  void dispose() {
    _ref.dispose();
    super.dispose();
  }

  Future<void> _pickProof() async {
    final res = await FilePicker.platform
        .pickFiles(type: FileType.image, withData: true);
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    if (f.size > AppConfig.maxFileBytes) {
      if (mounted) showMsg(context, 'Image is too large (max 10 MB).', error: true);
      return;
    }
    setState(() => _proof = f);
  }

  Future<void> _submit() async {
    final cart = context.read<CartProvider>();
    final user = context.read<AuthProvider>().user!;
    final isGcash = _method == PaymentMethod.gcash;

    if (isGcash && _ref.text.trim().length < 6) {
      showMsg(context, 'Enter the GCash reference number.', error: true);
      return;
    }
    if (!isGcash && !_atShop) {
      showMsg(context, 'Cash is accepted only while you are at the shop.', error: true);
      return;
    }

    setState(() => _loading = true);
    try {
      final ref = _db.newOrderRef();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final items = [];

      for (final c in cart.items) {
        String? path;
        if (c.file != null) {
          path = await _storage.upload(
              'orders/${user.uid}/${ref.id}/${stamp}_${c.file!.name}', c.file!);
        }
        items.add(c.toOrderItem(path));
      }

      String proofPath = '';
      if (isGcash && _proof != null) {
        proofPath = await _storage.upload(
            'orders/${user.uid}/${ref.id}/proof_${_proof!.name}', _proof!);
      }

      await _db.createOrder(ref, {
        'customerId': user.uid,
        'customerName': user.name,
        'items': items,
        'total': cart.total,
        'paymentMethod': _method,
        'paymentRef': isGcash ? _ref.text.trim() : '',
        'proofPath': proofPath,
        'paymentStatus': isGcash ? PaymentStatus.pending : PaymentStatus.unpaid,
        'status': isGcash ? OrderStatus.pendingVerification : OrderStatus.awaitingPayment,
        'atShop': !isGcash,
        'cashReceived': 0,
        'note': '',
      });

      cart.clear();
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: ref.id)));
      showMsg(context, 'Order submitted!');
    } catch (e) {
      if (mounted) showMsg(context, 'Could not submit order: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final isGcash = _method == PaymentMethod.gcash;
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Order Summary',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              for (final c in cart.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    Expanded(child: Text('${c.service.name} x${c.copies}')),
                    Text(peso(c.subtotal)),
                  ]),
                ),
              const Divider(),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(peso(cart.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18, color: kGreen)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Payment Method',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        RadioGroup<String>(
          groupValue: _method,
          onChanged: (v) {
            if (v != null) setState(() => _method = v);
          },
          child: Column(
            children: const [
              RadioListTile<String>(
                value: PaymentMethod.gcash,
                title: Text('GCash'),
                subtitle: Text('For orders submitted remotely'),
              ),
              RadioListTile<String>(
                value: PaymentMethod.cash,
                title: Text('Cash (in-store only)'),
                subtitle: Text('Only while you are at the shop. Staff receive the cash.'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (isGcash) ...[
          InfoBanner(
              'Send the exact amount to GCash ${AppConfig.gcashNumber} (${AppConfig.gcashName}), then enter the reference number below.',
              color: kPrimary,
              icon: Icons.account_balance_wallet_outlined),
          const SizedBox(height: 12),
          TextField(
            controller: _ref,
            decoration: const InputDecoration(labelText: 'GCash reference number'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickProof,
            icon: const Icon(Icons.upload),
            label: Text(_proof == null ? 'Upload proof of payment' : _proof!.name),
          ),
        ] else
          CheckboxListTile(
            value: _atShop,
            onChanged: (v) => setState(() => _atShop = v ?? false),
            title: const Text('I am at the shop right now'),
            subtitle: const Text('Cash-on-pickup is not available for remote orders.'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        const SizedBox(height: 12),
        const InfoBanner(
            'Your order stays pending until staff verify your payment. Only verified paid orders are printed.'),
        const SizedBox(height: 20),
        PrimaryButton(label: 'Submit Order', onPressed: _submit, loading: _loading),
      ]),
    );
  }
}