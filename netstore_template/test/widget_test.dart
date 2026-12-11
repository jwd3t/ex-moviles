import 'package:flutter_test/flutter_test.dart';
import 'package:netstore_template/models/cart_item.dart';
import 'package:netstore_template/models/product.dart';

void main() {
  test('Product.fromJson y CartItem calculan subtotal correctamente', () {
    final product = Product.fromJson({
      'id': 1,
      'title': 'Backpack',
      'price': 50,
      'description': 'Test description',
      'category': 'bags',
      'image': 'https://example.com/img.png',
      'rating': {'rate': 4.5, 'count': 10},
    });

    final item = CartItem.fromProduct(product, quantity: 3);

    expect(item.productId, 1);
    expect(item.price, 50.0);
    expect(item.subtotal, 150.0);
  });
}
