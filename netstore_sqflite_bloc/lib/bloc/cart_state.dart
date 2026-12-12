import '../models/cart_item.dart';

/// Estados posibles del carrito que escucha la UI con `BlocBuilder<CartBloc, CartState>`.
abstract class CartState {}

class CartInitial extends CartState {}

class CartLoading extends CartState {}

class CartLoaded extends CartState {
  final List<CartItem> items;

  CartLoaded(this.items);

  int get totalItemsCount =>
      items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      items.fold(0.0, (sum, item) => sum + item.subtotal);
}

class CartError extends CartState {
  final String message;
  CartError(this.message);
}
