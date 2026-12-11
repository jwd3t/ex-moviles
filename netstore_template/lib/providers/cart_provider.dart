import 'package:flutter/foundation.dart';

import '../database/cart_database.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Administra el estado en memoria del carrito y lo sincroniza con SQLite.
/// Cada vez que llama a `notifyListeners()`, las pantallas que usan
/// `context.watch<CartProvider>()` se redibujan automáticamente.
class CartProvider extends ChangeNotifier {
  final CartDatabase _db = CartDatabase.instance;

  List<CartItem> _items = [];
  List<CartItem> get items => List.unmodifiable(_items);

  /// Cantidad total de unidades (ideal para el Badge del tab Carrito).
  int get totalItemsCount =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  /// Monto total a pagar (suma de price * quantity de cada ítem).
  double get totalPrice =>
      _items.fold(0.0, (sum, item) => sum + item.subtotal);

  /// Carga el carrito persistido al abrir la app.
  Future<void> loadCart() async {
    _items = await _db.getAllItems();
    notifyListeners();
  }

  /// Agrega un producto (o suma +1 si ya estaba en el carrito).
  Future<void> addProduct(Product product) async {
    await _db.addOrIncrement(CartItem.fromProduct(product));
    await loadCart();
  }

  /// Suma +1 a un item existente en el carrito.
  Future<void> incrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity + 1);
    await loadCart();
  }

  /// Resta -1 a un item (si llega a 0, se elimina de SQLite).
  Future<void> decrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity - 1);
    await loadCart();
  }

  /// Elimina completamente un item del carrito.
  Future<void> removeItem(int productId) async {
    await _db.deleteItem(productId);
    await loadCart();
  }

  /// Vacía todo el carrito.
  Future<void> clear() async {
    await _db.clearCart();
    await loadCart();
  }
}
