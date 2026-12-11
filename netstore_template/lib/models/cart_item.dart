import 'product.dart';

/// Representa un producto guardado en el carrito local (SQLite).
/// [MODIFICAR] Si agregas o quitas columnas en la tabla, actualiza también:
/// 1) este modelo (`toMap` y `fromMap`),
/// 2) el `CREATE TABLE` en `lib/database/cart_database.dart`.
class CartItem {
  final int productId; // PRIMARY KEY (evita filas duplicadas automáticamente)
  final String title;
  final double price;
  final String image;
  int quantity;

  CartItem({
    required this.productId,
    required this.title,
    required this.price,
    required this.image,
    this.quantity = 1,
  });

  /// Subtotal de esta fila (precio x cantidad).
  double get subtotal => price * quantity;

  /// Crea un CartItem a partir de un Product del API.
  factory CartItem.fromProduct(Product product, {int quantity = 1}) {
    return CartItem(
      productId: product.id,
      title: product.title,
      price: product.price,
      image: product.image,
      quantity: quantity,
    );
  }

  /// Convierte el objeto a Map para insertarlo/actualizarlo en SQLite.
  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'title': title,
      'price': price,
      'image': image,
      'quantity': quantity,
    };
  }

  /// Reconstruye el objeto desde una fila leída de SQLite.
  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      productId: map['productId'] as int,
      title: map['title'] as String,
      price: (map['price'] as num).toDouble(),
      image: map['image'] as String,
      quantity: map['quantity'] as int,
    );
  }
}
