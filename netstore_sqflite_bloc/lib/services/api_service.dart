import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/product.dart';

/// Servicio encargado de consumir el API REST.
class ApiService {
  /// Obtiene el listado completo de productos.
  Future<List<Product>> fetchProducts() async {
    final uri = Uri.parse(AppConfig.productsEndpoint);
    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Error HTTP ${response.statusCode} al obtener productos');
    }

    final decoded = jsonDecode(response.body);

    // [MODIFICAR] Caso A (fakestoreapi): el JSON raíz es una LISTA `[ {...}, {...} ]`
    final List<dynamic> items = decoded as List<dynamic>;

    // [MODIFICAR] Caso B (pokeapi, rickandmorty, etc.): si el JSON raíz es un OBJETO
    // con una llave como `results` o `data`, comenta la línea anterior y usa:
    // final List<dynamic> items = (decoded as Map<String, dynamic>)['results'] as List<dynamic>;

    return items
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
