# Acordeón de Plantillas — Examen Final (`1ACC0238`)

> **Regla de oro para asegurar puntos rápido:**
> 1. Primero crea el proyecto y asegúrate de que **compile y corra**.
> 2. Configura siempre `minSdk = 24` (`android/app/build.gradle.kts`) y `<uses-permission android:name="android.permission.INTERNET" />` (`AndroidManifest.xml`).
> 3. Usa nombres en **inglés** y carpetas: `models/`, `services/`, `database/`, `views/` (+ `providers/` o `bloc/`).
> 4. Haz primero **API + Lista + Detalle**, y **después** la BD local.

---

## Caso 1: Flutter + `http` + `sqflite` + `Provider`
*(Ya lo tienes listo y funcionando en [netstore_template](file:///c:/Users/juan/Desktop/AplicacionesMoviles/Examen_final_practica/netstore_template).)*

### Dependencias (`pubspec.yaml`)
```yaml
http: ^1.2.2
sqflite: ^2.3.3
path: ^1.9.0
provider: ^6.1.2
```
### Las 5 piezas clave
1. **Model (`fromJson`):** `price: (json['price'] as num?)?.toDouble() ?? 0.0`
2. **API (`ApiService`):** `http.get(Uri.parse(url))` → `jsonDecode(res.body)` → `.map((e) => Product.fromJson(e)).toList()`
3. **DB (`CartDatabase`):** Singleton + `openDatabase(join(await getDatabasesPath(), 'app.db'), ...)` + `CREATE TABLE` con `productId INTEGER PRIMARY KEY`.
4. **Estado (`CartProvider`):** `extends ChangeNotifier`, llama a DB y luego `notifyListeners()`.
5. **UI:** `FutureBuilder` en `initState()`, `Navigator.push` al detalle, `context.watch<CartProvider>()` para leer y `context.read<CartProvider>()` en `onPressed`.

---

## Caso 2: Flutter + `http` + `sqflite` + `BLoC` (usando `Cubit`)
> **¿Por qué `Cubit`?** Es parte oficial de `flutter_bloc`, pero **no necesita crear clases de Eventos**. Solo llamas funciones y haces `emit(nuevoEstado)`.

### Dependencias (`pubspec.yaml`)
```yaml
http: ^1.2.2
sqflite: ^2.3.3
path: ^1.9.0
flutter_bloc: ^8.1.6
```

### 1. `lib/cubits/cart_cubit.dart` (Reemplaza a `CartProvider`)
```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '../database/cart_database.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// El estado es directamente la lista del carrito: List<CartItem>
class CartCubit extends Cubit<List<CartItem>> {
  final CartDatabase _db = CartDatabase.instance;

  CartCubit() : super(const []);

  Future<void> loadCart() async {
    final items = await _db.getAllItems();
    emit(items); // Notifica a la UI (igual que notifyListeners)
  }

  Future<void> addProduct(Product product) async {
    await _db.addOrIncrement(CartItem.fromProduct(product));
    await loadCart();
  }

  Future<void> removeItem(int productId) async {
    await _db.deleteItem(productId);
    await loadCart();
  }

  Future<void> updateQty(int productId, int qty) async {
    await _db.updateQuantity(productId, qty);
    await loadCart();
  }

  double get totalPrice =>
      state.fold(0.0, (sum, item) => sum + item.subtotal);
}
```

### 2. `lib/main.dart` (Reemplaza `ChangeNotifierProvider` por `BlocProvider`)
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    BlocProvider(
      create: (_) => CartCubit()..loadCart(),
      child: const MyApp(),
    ),
  );
}
```

### 3. En las vistas (`CartScreen` y `ProductDetailScreen`)
```dart
// Leer y redibujar (reemplaza context.watch):
BlocBuilder<CartCubit, List<CartItem>>(
  builder: (context, items) {
    final total = context.read<CartCubit>().totalPrice;
    return Text('Items: ${items.length} | Total: \$$total');
  },
)

// Ejecutar acción en botón (igual que Provider):
onPressed: () => context.read<CartCubit>().addProduct(product),
```
*(Nota: `ApiService`, `Product`, `CartItem`, `CartDatabase` y `ProductsScreen` quedan **100% idénticos** al Caso 1.)*

---

## Caso 3: Flutter + `drift` (ORM SQLite)
*(Alternativa a `sqflite` cuando el enunciado pide `drift`.)*

### Dependencias (`pubspec.yaml`)
```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.2
  provider: ^6.1.2
  drift: ^2.20.0
  sqlite3_flutter_libs: ^0.5.24
  path_provider: ^2.1.4
  path: ^1.9.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  drift_dev: ^2.20.0
  build_runner: ^2.4.12
```

### 1. `lib/database/app_database.dart`
```dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// OBLIGATORIO: debe coincidir con el nombre de este archivo
part 'app_database.g.dart';

/// [MODIFICAR] Columnas de tu tabla
class CartItems extends Table {
  IntColumn get productId => integer()();
  TextColumn get title => text()();
  RealColumn get price => real()();
  TextColumn get image => text()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {productId};
}

@DriftDatabase(tables: [CartItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // READ
  Future<List<CartItem>> getAllItems() => select(cartItems).get();

  // CREATE / INCREMENT
  Future<void> addOrIncrement({
    required int productId,
    required String title,
    required double price,
    required String image,
  }) async {
    final existing = await (select(cartItems)
          ..where((t) => t.productId.equals(productId)))
        .getSingleOrNull();

    if (existing == null) {
      await into(cartItems).insert(CartItemsCompanion.insert(
        productId: Value(productId),
        title: title,
        price: price,
        image: image,
      ));
    } else {
      await (update(cartItems)..where((t) => t.productId.equals(productId)))
          .write(CartItemsCompanion(quantity: Value(existing.quantity + 1)));
    }
  }

  // UPDATE QTY
  Future<void> updateQuantity(int productId, int qty) async {
    if (qty <= 0) {
      await deleteItem(productId);
      return;
    }
    await (update(cartItems)..where((t) => t.productId.equals(productId)))
        .write(CartItemsCompanion(quantity: Value(qty)));
  }

  // DELETE
  Future<void> deleteItem(int productId) =>
      (delete(cartItems)..where((t) => t.productId.equals(productId))).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'netstore_drift.sqlite'));
    return NativeDatabase(file);
  });
}
```

### 2. Comando OBLIGATORIO para generar `app_database.g.dart`
```bash
dart run build_runner build --delete-conflicting-outputs
```
*(Tip: si después cambias una columna en `CartItems`, vuelve a correr ese comando y sube `schemaVersion` o desinstala la app del emulador.)*

---

## Caso 4: iOS Nativo (`SwiftUI + MVVM + SQLite3 + URLSession`)
*(Basado en la grabación de clase `semana15_ios` y `Dtabase IOS.txt`.)*

### 1. Modelo (`models/Product.swift` o `Usuario.swift`)
```swift
import Foundation

struct Product: Identifiable, Codable {
    var id: Int32 = 0
    var title: String
    var price: Double
    var image: String
}
```

### 2. API con `URLSession` + `Codable` (`services/ApiService.swift`)
```swift
import Foundation

class ApiService {
    func fetchProducts() async throws -> [Product] {
        guard let url = URL(string: "https://fakestoreapi.com/products") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode([Product].self, from: data)
    }
}
```

### 3. Persistencia `SQLite3` (`database/DatabaseManager.swift`)
- Usa el archivo oficial del profe: [Dtabase IOS.txt](file:///C:/Users/juan/Documents/Clases/Blackboard-CLI/cuadernos/%5B1ACC0238-2620-4948%5D%20Aplicaciones%20para%20Dispositivos%20M%C3%B3viles%20-%20Presencial/02_MATERIALES_Y_CLASES/Unidad%204%20_%20Aprendizaje%20Continuo%20&%20Complementary%20Topics/Semana%2014%20_%20Networking%20in%20iOS%20&%20Local%20Data%20Persistance%20in%20iOS/Dtabase%20IOS.txt).
- **No olvides:** `sqlite3_bind_*` empieza en **1**, `sqlite3_column_*` empieza en **0**, y siempre cerrar con `sqlite3_finalize(statement)`.

### 4. ViewModel (`viewmodels/UsuarioViewModel.swift`)
```swift
import Foundation
import Combine

class UsuarioViewModel: ObservableObject {
    @Published var usuarios: [Usuario] = []

    func cargarUsuarios() {
        usuarios = DatabaseManager.shared.obtenerUsuarios()
    }
    func agregarUsuario(_ u: Usuario) {
        DatabaseManager.shared.insertarUsuario(usuario: u)
        cargarUsuarios()
    }
    func eliminarUsuario(id: Int32) {
        DatabaseManager.shared.eliminarUsuario(id: id)
        cargarUsuarios()
    }
    func actualizarUsuario(_ u: Usuario) {
        DatabaseManager.shared.actualizarUsuario(usuario: u)
        cargarUsuarios()
    }
}
```

### 5. Las 3 vistas mínimas
- **Vista creadora:** `@StateObject var vm = UsuarioViewModel()` + `NavigationView` + `NavigationLink`.
- **Lista:** `@ObservedObject var vm: UsuarioViewModel` + `List { ForEach(vm.usuarios) { ... } }` + `.onAppear { vm.cargarUsuarios() }`.
- **Editar (fija del profe):** precargar `@State` en `init`, llamar `vm.actualizarUsuario(...)` y cerrar con `@Environment(\.dismiss) var dismiss`.
- *(Guía completa con todo el código SwiftUI en [guia_examen_final_ios.md](file:///C:/Users/juan/.gemini/antigravity/brain/5b573342-f41c-4d57-8a2d-f2129c9b5b30/guia_examen_final_ios.md).)*
