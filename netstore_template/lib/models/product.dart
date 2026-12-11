/// Representa un ítem devuelto por el API REST.
/// [MODIFICAR] Ajusta los atributos y las llaves `json['...']` según el JSON de tu examen.
class Product {
  final int id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String image;
  final double rating; // En fakestore viene anidado en json['rating']['rate']
  final int ratingCount; // En fakestore viene anidado en json['rating']['count']

  Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.image,
    required this.rating,
    required this.ratingCount,
  });

  /// Convierte un Map JSON en un objeto Product.
  factory Product.fromJson(Map<String, dynamic> json) {
    // [MODIFICAR] Si el API NO tiene objeto anidado `rating`, reemplaza estas líneas
    // por ejemplo: `rating: (json['rating'] as num?)?.toDouble() ?? 0.0`
    final ratingMap = json['rating'] as Map<String, dynamic>?;

    return Product(
      id: json['id'] as int,
      title: json['title']?.toString() ?? '',
      // Truco seguro: si el API manda `10` (int) en vez de `10.0` (double), `(as num).toDouble()` no falla.
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      rating: (ratingMap?['rate'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (ratingMap?['count'] as num?)?.toInt() ?? 0,
    );
  }
}
