import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Provider (MVVM) conectado a Drift ORM en lugar de sqflite.
class CartProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;

  List<CartItem> _items = [];
  List<CartItem> get items => List.unmodifiable(_items);

  int get totalItemsCount =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      _items.fold(0.0, (sum, item) => sum + item.subtotal);

  Future<void> loadCart() async {
    final rows = await _db.getAllItems();
    _items = rows
        .map(
          (row) => CartItem(
            productId: row.productId,
            title: row.title,
            price: row.price,
            image: row.image,
            quantity: row.quantity,
          ),
        )
        .toList();
    notifyListeners();
  }

  Future<void> addProduct(Product product) async {
    await _db.addOrIncrement(
      productId: product.id,
      title: product.title,
      price: product.price,
      image: product.image,
    );
    await loadCart();
  }

  Future<void> incrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity + 1);
    await loadCart();
  }

  Future<void> decrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity - 1);
    await loadCart();
  }

  Future<void> removeItem(int productId) async {
    await _db.deleteItem(productId);
    await loadCart();
  }

  Future<void> clear() async {
    await _db.clearCart();
    await loadCart();
  }
}
