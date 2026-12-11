import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// OBLIGATORIO: debe coincidir con el nombre de este archivo
part 'app_database.g.dart';

/// [MODIFICAR] Tabla del carrito en Drift (ORM sobre SQLite).
class CartItemsTable extends Table {
  IntColumn get productId => integer()();
  TextColumn get title => text()();
  RealColumn get price => real()();
  TextColumn get image => text()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {productId};
}

@DriftDatabase(tables: [CartItemsTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase._internal() : super(_openConnection());
  static final AppDatabase instance = AppDatabase._internal();

  @override
  int get schemaVersion => 1;

  /// READ: Devuelve todos los items guardados en SQLite.
  Future<List<CartItemsTableData>> getAllItems() =>
      select(cartItemsTable).get();

  /// CREATE / INCREMENT: Si ya existe, suma +1 a la cantidad; si no, lo inserta.
  Future<void> addOrIncrement({
    required int productId,
    required String title,
    required double price,
    required String image,
  }) async {
    final existing = await (select(cartItemsTable)
          ..where((t) => t.productId.equals(productId)))
        .getSingleOrNull();

    if (existing == null) {
      await into(cartItemsTable).insert(
        CartItemsTableCompanion.insert(
          productId: Value(productId),
          title: title,
          price: price,
          image: image,
        ),
      );
    } else {
      await (update(cartItemsTable)
            ..where((t) => t.productId.equals(productId)))
          .write(CartItemsTableCompanion(quantity: Value(existing.quantity + 1)));
    }
  }

  /// UPDATE: Actualiza la cantidad (si llega a <= 0, elimina la fila).
  Future<void> updateQuantity(int productId, int qty) async {
    if (qty <= 0) {
      await deleteItem(productId);
      return;
    }
    await (update(cartItemsTable)..where((t) => t.productId.equals(productId)))
        .write(CartItemsTableCompanion(quantity: Value(qty)));
  }

  /// DELETE: Elimina un producto por ID.
  Future<void> deleteItem(int productId) =>
      (delete(cartItemsTable)..where((t) => t.productId.equals(productId))).go();

  /// DELETE ALL: Vacía el carrito completo.
  Future<void> clearCart() => delete(cartItemsTable).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'netstore_drift.sqlite'));
    return NativeDatabase(file);
  });
}
