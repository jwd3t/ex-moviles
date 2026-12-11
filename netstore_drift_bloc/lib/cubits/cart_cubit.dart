import 'package:flutter_bloc/flutter_bloc.dart';

import '../database/app_database.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Cubit (BLoC simplificado) conectado a Drift ORM.
class CartCubit extends Cubit<List<CartItem>> {
  final AppDatabase _db = AppDatabase.instance;

  CartCubit() : super(const []);

  int get totalItemsCount => state.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice => state.fold(0.0, (sum, item) => sum + item.subtotal);

  Future<void> loadCart() async {
    final rows = await _db.getAllItems();
    final items = rows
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
    emit(items);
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
