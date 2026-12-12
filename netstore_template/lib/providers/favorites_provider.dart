import 'package:flutter/foundation.dart';

import '../database/favorites_database.dart';
import '../models/product.dart';

/// Estado reactivo de Favoritos sincronizado con SQLite.
class FavoritesProvider extends ChangeNotifier {
  final FavoritesDatabase _db = FavoritesDatabase.instance;

  List<Product> _favorites = [];
  List<Product> get favorites => List.unmodifiable(_favorites);

  bool isFavorite(int productId) =>
      _favorites.any((product) => product.id == productId);

  Future<void> loadFavorites() async {
    _favorites = await _db.getAllFavorites();
    notifyListeners();
  }

  Future<void> toggleFavorite(Product product) async {
    await _db.toggleFavorite(product);
    await loadFavorites();
  }
}
