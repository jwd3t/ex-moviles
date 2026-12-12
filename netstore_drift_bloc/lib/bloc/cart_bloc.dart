import 'package:flutter_bloc/flutter_bloc.dart';

import '../database/app_database.dart';
import '../models/cart_item.dart';
import 'cart_event.dart';
import 'cart_state.dart';

/// BLoC formal (Event + State + Bloc) conectado a Drift ORM.
class CartBloc extends Bloc<CartEvent, CartState> {
  final AppDatabase _db = AppDatabase.instance;

  CartBloc() : super(CartInitial()) {
    on<LoadCartEvent>(_onLoadCart);
    on<AddProductEvent>(_onAddProduct);
    on<IncrementItemEvent>(_onIncrementItem);
    on<DecrementItemEvent>(_onDecrementItem);
    on<RemoveItemEvent>(_onRemoveItem);
    on<ClearCartEvent>(_onClearCart);
  }

  Future<void> _emitUpdatedCart(Emitter<CartState> emit) async {
    try {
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
      emit(CartLoaded(items));
    } catch (e) {
      emit(CartError(e.toString()));
    }
  }

  Future<void> _onLoadCart(LoadCartEvent event, Emitter<CartState> emit) async {
    emit(CartLoading());
    await _emitUpdatedCart(emit);
  }

  Future<void> _onAddProduct(
    AddProductEvent event,
    Emitter<CartState> emit,
  ) async {
    await _db.addOrIncrement(
      productId: event.product.id,
      title: event.product.title,
      price: event.product.price,
      image: event.product.image,
    );
    await _emitUpdatedCart(emit);
  }

  Future<void> _onIncrementItem(
    IncrementItemEvent event,
    Emitter<CartState> emit,
  ) async {
    await _db.updateQuantity(event.item.productId, event.item.quantity + 1);
    await _emitUpdatedCart(emit);
  }

  Future<void> _onDecrementItem(
    DecrementItemEvent event,
    Emitter<CartState> emit,
  ) async {
    await _db.updateQuantity(event.item.productId, event.item.quantity - 1);
    await _emitUpdatedCart(emit);
  }

  Future<void> _onRemoveItem(
    RemoveItemEvent event,
    Emitter<CartState> emit,
  ) async {
    await _db.deleteItem(event.productId);
    await _emitUpdatedCart(emit);
  }

  Future<void> _onClearCart(
    ClearCartEvent event,
    Emitter<CartState> emit,
  ) async {
    await _db.clearCart();
    await _emitUpdatedCart(emit);
  }
}
