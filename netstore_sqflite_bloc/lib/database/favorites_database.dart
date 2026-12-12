import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/product.dart';

/// Base de datos SQLite independiente para Favoritos.
/// Si en el examen NO piden favoritos, pon `AppConfig.enableFavorites = false`
/// (o borra este archivo, `favorites_provider.dart` y `favorites_screen.dart`).
class FavoritesDatabase {
  FavoritesDatabase._internal();
  static final FavoritesDatabase instance = FavoritesDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = join(await getDatabasesPath(), 'favorites.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE favorites (
            id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            price REAL NOT NULL,
            description TEXT NOT NULL,
            category TEXT NOT NULL,
            image TEXT NOT NULL,
            rating REAL NOT NULL,
            ratingCount INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<List<Product>> getAllFavorites() async {
    final db = await database;
    final rows = await db.query('favorites');
    return rows
        .map(
          (row) => Product(
            id: row['id'] as int,
            title: row['title'] as String,
            price: (row['price'] as num).toDouble(),
            description: row['description'] as String,
            category: row['category'] as String,
            image: row['image'] as String,
            rating: (row['rating'] as num).toDouble(),
            ratingCount: row['ratingCount'] as int,
          ),
        )
        .toList();
  }

  Future<void> toggleFavorite(Product product) async {
    final db = await database;
    final existing = await db.query(
      'favorites',
      where: 'id = ?',
      whereArgs: [product.id],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      await db.delete('favorites', where: 'id = ?', whereArgs: [product.id]);
    } else {
      await db.insert(
        'favorites',
        {
          'id': product.id,
          'title': product.title,
          'price': product.price,
          'description': product.description,
          'category': product.category,
          'image': product.image,
          'rating': product.rating,
          'ratingCount': product.ratingCount,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }
}
