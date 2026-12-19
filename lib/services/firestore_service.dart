import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../models/order_model.dart';
import '../models/service_item.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  CollectionReference get _services => _db.collection('services');
  CollectionReference get _orders => _db.collection('orders');
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  // ---------------- Services ----------------
  Stream<List<ServiceItem>> servicesStream({bool onlyActive = true}) {
    return _services.snapshots().map((s) {
      final list = s.docs.map(ServiceItem.fromDoc).toList();
      final out = onlyActive ? list.where((e) => e.active).toList() : list;
      out.sort((a, b) => a.name.compareTo(b.name));
      return out;
    });
  }

  Future<void> saveService(ServiceItem s) async {
    if (s.id.isEmpty) {
      await _services.add(s.toMap());
    } else {
      await _services.doc(s.id).set(s.toMap());
    }
  }

  Future<void> setServiceActive(String id, bool active) =>
      _services.doc(id).update({'active': active});

  Future<void> seedSampleServices() async {
    const samples = [
      ServiceItem(
          id: '',
          name: 'Document Printing',
          description: 'Print PDF, Word, and image files in black-and-white or color.',
          bwPrice: 3,
          colorPrice: 8),
      ServiceItem(
          id: '',
          name: 'Photocopying',
          description: 'Bring your paper original to the shop for copying.',
          bwPrice: 2,
          colorPrice: 6,
          requiresFile: false),
      ServiceItem(
          id: '',
          name: 'Scanning',
          description: 'Scan your paper documents into digital files.',
          bwPrice: 5,
          colorPrice: 10,
          requiresFile: false),
      ServiceItem(
          id: '',
          name: 'Photo Printing',
          description: 'High-quality photo prints on photo paper.',
          bwPrice: 10,
          colorPrice: 15),
    ];
    for (final s in samples) {
      await saveService(s);
    }
  }

  // ---------------- Orders ----------------
  DocumentReference newOrderRef() => _orders.doc();

  Future<void> createOrder(DocumentReference ref, Map<String, dynamic> data) {
    return ref.set({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<OrderModel>> customerOrders(String uid) {
    return _orders.where('customerId', isEqualTo: uid).snapshots().map((s) {
      final list = s.docs.map(OrderModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<OrderModel>> allOrders() {
    return _orders.snapshots().map((s) {
      final list = s.docs.map(OrderModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<OrderModel?> orderStream(String id) {
    return _orders
        .doc(id)
        .snapshots()
        .map((d) => d.exists ? OrderModel.fromDoc(d) : null);
  }

  /// Staff: marks a remote (GCash) payment as verified.
  Future<void> verifyPayment(OrderModel o) {
    return _orders.doc(o.id).update({
      'paymentStatus': PaymentStatus.verified,
      'status': OrderStatus.queued,
      'verifiedBy': _uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Staff: rejects an invalid payment and cancels the order.
  Future<void> rejectPayment(OrderModel o, String reason) {
    return _orders.doc(o.id).update({
      'paymentStatus': PaymentStatus.rejected,
      'status': OrderStatus.cancelled,
      'note': reason,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Staff: records cash received at the counter (customer physically present).
  Future<void> recordCash(OrderModel o, double received) {
    return _orders.doc(o.id).update({
      'paymentMethod': PaymentMethod.cash,
      'paymentStatus': PaymentStatus.verified,
      'status': OrderStatus.queued,
      'cashReceived': received,
      'verifiedBy': _uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Staff: updates the order status. Blocks unpaid orders from the queue.
  Future<void> updateStatus(OrderModel o, String status) async {
    if (OrderStatus.needsVerifiedPayment.contains(status) &&
        o.paymentStatus != PaymentStatus.verified) {
      throw Exception('Payment must be verified before this status.');
    }
    await _orders.doc(o.id).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}