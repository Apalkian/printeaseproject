import 'package:file_picker/file_picker.dart';

import 'service_item.dart';

class CartItem {
  final String id;
  final ServiceItem service;
  final PlatformFile? file;
  final String paperSize;
  final String colorMode;
  final String sides;
  final String paperType;
  final String pageRange;
  final int pages;
  int copies;

  CartItem({
    required this.id,
    required this.service,
    this.file,
    required this.paperSize,
    required this.colorMode,
    required this.sides,
    required this.paperType,
    this.pageRange = 'All',
    required this.pages,
    required this.copies,
  });

  bool get isColor => colorMode == 'Color';

  double get unitPrice =>
      service.priceFor(color: isColor, pages: pages, copies: 1);

  double get subtotal => service.priceFor(color: isColor, pages: pages, copies: copies);

  Map<String, dynamic> toOrderItem(String? filePath) => {
        'serviceId': service.id,
        'serviceName': service.name,
        'fileName': file?.name ?? '',
        'filePath': filePath ?? '',
        'paperSize': paperSize,
        'colorMode': colorMode,
        'sides': sides,
        'paperType': paperType,
        'pageRange': pageRange,
        'pages': pages,
        'copies': copies,
        'subtotal': subtotal,
      };
}
