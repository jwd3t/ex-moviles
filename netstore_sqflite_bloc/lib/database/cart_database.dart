import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../config/app_config.dart';
import '../models/cart_item.dart';

/// Helper Singleton para persistir el carrito en SQLite usando `sqflite`.
class CartDatabase {
  // Singleton: una única instancia abierta para toda la app
  CartDatabase._internal();
  static final CartDatabase instance = CartDatabase._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = join(dbPath, AppConfig.dbName);

    return openDatabase(
      fullPath,
      version: AppConfig.dbVersion,
      onCreate: (db, version) async {
        // [MODIFICAR] Si cambias atributos en CartItem, edita estas columnas aquí
        await db.execute('''
          CREATE TABLE ${AppConfig.cartTable} (
            productId INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            price REAL NOT NULL,
            image TEXT NOT NULL,
            quantity INTEGER NOT NULL
          )
        ''');
      },
      // [TIP EXAMEN] Si ya corriste la app y cambiaste columnas, sube `dbVersion` en AppConfig
      // o desinstala la app del emulador y vuelve a correr.
    );
  }

  /// READ: Devuelve todos los items guardados en el carrito.
  Future<List<CartItem>> getAllItems() async {
    final db = await database;
    final rows = await db.query(AppConfig.cartTable);
    return rows.map(CartItem.fromMap).toList();
  }

  /// CREATE / INCREMENT: Si el producto ya existe, incrementa su cantidad; si no, lo inserta.
  Future<void> addOrIncrement(CartItem item) async {
    final db = await database;
    final existing = await db.query(
      AppConfig.cartTable,
      where: 'productId = ?',
      whereArgs: [item.productId],
      limit: 1,
    );

    if (existing.isEmpty) {
      await db.insert(
        AppConfig.cartTable,
        item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      final currentQty = existing.first['quantity'] as int;
      await db.update(
        AppConfig.cartTable,
        {'quantity': currentQty + 1},
        where: 'productId = ?',
        whereArgs: [item.productId],
      );
    }
  }

  /// UPDATE: Actualiza la cantidad exacta de un producto.
  Future<void> updateQuantity(int productId, int newQuantity) async {
    final db = await database;
    if (newQuantity <= 0) {
      await deleteItem(productId);
      return;
    }
    await db.update(
      AppConfig.cartTable,
      {'quantity': newQuantity},
      where: 'productId = ?',
      whereArgs: [productId],
    );
  }

  /// DELETE: Elimina un producto del carrito por su productId.
  Future<void> deleteItem(int productId) async {
    final db = await database;
    await db.delete(
      AppConfig.cartTable,
      where: 'productId = ?',
      whereArgs: [productId],
    );
  }

  /// DELETE ALL: Útil si en el examen piden un botón "Vaciar carrito".
  Future<void> clearCart() async {
    final db = await database;
    await db.delete(AppConfig.cartTable);
  }
}
