import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceItem {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final double bwPrice; // per page, black & white
  final double colorPrice; // per page, color
  final bool requiresFile; // false for photocopy/scan of a paper original
  final bool active;

  const ServiceItem({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl = '',
    required this.bwPrice,
    required this.colorPrice,
    this.requiresFile = true,
    this.active = true,
  });

  factory ServiceItem.fromDoc(DocumentSnapshot doc) {
    final m = (doc.data() as Map<String, dynamic>?) ?? {};
    return ServiceItem(
      id: doc.id,
      name: m['name'] ?? '',
      description: m['description'] ?? '',
      imageUrl: m['imageUrl'] ?? '',
      bwPrice: (m['bwPrice'] ?? 0).toDouble(),
      colorPrice: (m['colorPrice'] ?? 0).toDouble(),
      requiresFile: m['requiresFile'] ?? true,
      active: m['active'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'imageUrl': imageUrl,
        'bwPrice': bwPrice,
        'colorPrice': colorPrice,
        'requiresFile': requiresFile,
        'active': active,
      };

  double priceFor({required bool color, required int pages, required int copies}) =>
      pages * copies * (color ? colorPrice : bwPrice);
}
