import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String id;
  final String customerId;
  final String customerName;
  final List<Map<String, dynamic>> items;
  final double total;
  final String paymentMethod;
  final String paymentStatus;
  final String paymentRef;
  final String proofPath;
  final String status;
  final bool atShop;
  final double cashReceived;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OrderModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.items,
    required this.total,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.paymentRef,
    required this.proofPath,
    required this.status,
    required this.atShop,
    required this.cashReceived,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  String get code => 'PE-${id.substring(0, 6).toUpperCase()}';

  String get serviceSummary {
    final names = items.map((e) => e['serviceName'] ?? '').toSet().toList();
    return names.join(', ');
  }

  factory OrderModel.fromDoc(DocumentSnapshot doc) {
    final m = (doc.data() as Map<String, dynamic>?) ?? {};
    DateTime ts(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();
    return OrderModel(
      id: doc.id,
      customerId: m['customerId'] ?? '',
      customerName: m['customerName'] ?? '',
      items: List<Map<String, dynamic>>.from(
          (m['items'] ?? []).map((e) => Map<String, dynamic>.from(e))),
      total: (m['total'] ?? 0).toDouble(),
      paymentMethod: m['paymentMethod'] ?? '',
      paymentStatus: m['paymentStatus'] ?? '',
      paymentRef: m['paymentRef'] ?? '',
      proofPath: m['proofPath'] ?? '',
      status: m['status'] ?? '',
      atShop: m['atShop'] ?? false,
      cashReceived: (m['cashReceived'] ?? 0).toDouble(),
      note: m['note'] ?? '',
      createdAt: ts(m['createdAt']),
      updatedAt: ts(m['updatedAt']),
    );
  }
}
