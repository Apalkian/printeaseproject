import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.role = Roles.customer,
  });

  factory AppUser.fromDoc(DocumentSnapshot doc) {
    final m = (doc.data() as Map<String, dynamic>?) ?? {};
    return AppUser(
      uid: doc.id,
      name: m['name'] ?? '',
      email: m['email'] ?? '',
      phone: m['phone'] ?? '',
      role: m['role'] ?? Roles.customer,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
