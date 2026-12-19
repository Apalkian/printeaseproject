import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isEmpty => _items.isEmpty;
  double get total => _items.fold(0, (sum, e) => sum + e.subtotal);

  void add(CartItem item) {
    _items.add(item);
    notifyListeners();
  }

  void changeCopies(CartItem item, int delta) {
    final next = item.copies + delta;
    if (next < 1 || next > 999) return;
    item.copies = next;
    notifyListeners();
  }

  void remove(CartItem item) {
    _items.remove(item);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
