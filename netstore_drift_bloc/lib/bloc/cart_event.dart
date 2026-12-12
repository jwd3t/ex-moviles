import '../models/cart_item.dart';
import '../models/product.dart';

/// Eventos que dispara la UI hacia el CartBloc usando `context.read<CartBloc>().add(...)`.
abstract class CartEvent {}

class LoadCartEvent extends CartEvent {}

class AddProductEvent extends CartEvent {
  final Product product;
  AddProductEvent(this.product);
}

class IncrementItemEvent extends CartEvent {
  final CartItem item;
  IncrementItemEvent(this.item);
}

class DecrementItemEvent extends CartEvent {
  final CartItem item;
  DecrementItemEvent(this.item);
}

class RemoveItemEvent extends CartEvent {
  final int productId;
  RemoveItemEvent(this.productId);
}

class ClearCartEvent extends CartEvent {}
