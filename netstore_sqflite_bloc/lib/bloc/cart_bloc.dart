import 'package:flutter_bloc/flutter_bloc.dart';

import '../database/cart_database.dart';
import '../models/cart_item.dart';
import 'cart_event.dart';
import 'cart_state.dart';

/// BLoC formal (Event + State + Bloc) conectado a SQLite (`sqflite`).
class CartBloc extends Bloc<CartEvent, CartState> {
  final CartDatabase _db = CartDatabase.instance;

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
      final items = await _db.getAllItems();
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
    await _db.addOrIncrement(CartItem.fromProduct(event.product));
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
