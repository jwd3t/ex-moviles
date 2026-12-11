import 'package:flutter_bloc/flutter_bloc.dart';

import '../database/cart_database.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Cubit (BLoC simplificado): el estado es directamente la lista del carrito.
/// No requiere clases de Eventos; la UI llama funciones y `emit()` redibuja todo.
class CartCubit extends Cubit<List<CartItem>> {
  final CartDatabase _db = CartDatabase.instance;

  CartCubit() : super(const []);

  /// Total de unidades en el carrito (para el Badge).
  int get totalItemsCount => state.fold(0, (sum, item) => sum + item.quantity);

  /// Total a pagar (suma de price * quantity).
  double get totalPrice => state.fold(0.0, (sum, item) => sum + item.subtotal);

  /// Carga el carrito persistido desde SQLite.
  Future<void> loadCart() async {
    final items = await _db.getAllItems();
    emit(items);
  }

  /// Agrega un producto (o suma +1 si ya estaba en el carrito).
  Future<void> addProduct(Product product) async {
    await _db.addOrIncrement(CartItem.fromProduct(product));
    await loadCart();
  }

  /// Suma +1 a un item existente.
  Future<void> incrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity + 1);
    await loadCart();
  }

  /// Resta -1 a un item (si llega a 0 se elimina de SQLite).
  Future<void> decrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity - 1);
    await loadCart();
  }

  /// Elimina completamente un item.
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
