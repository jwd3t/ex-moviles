# Plantilla Modificable — Examen Flutter (`NetStore` / API + SQLite)

> **Stack elegido:** `http` + `sqflite` + `path` + `provider` (Material 3).  
> **¿Por qué `sqflite` + `provider` y no `drift`?** Porque no necesita `build_runner` ni archivos `.g.dart`; en un examen con tiempo límite es muchísimo más rápido de editar y menos propenso a errores de generación.  
> **Estructura pensada para examen:** Todo lo que suele cambiar (URL del API, nombre de la app, tabla, moneda, color) está centralizado y comentado con `[MODIFICAR]`.

---

## 0. Configuración previa del proyecto (Obligatoria)

### `pubspec.yaml`
```yaml
dependencies:
  flutter:
    sdk: flutter
  # [MODIFICAR] Si usas otra librería de red o estado, cámbiala aquí y haz `flutter pub get`
  http: ^1.2.2
  sqflite: ^2.3.3
  path: ^1.9.0
  provider: ^6.1.2
```
Ejecuta en terminal:
```bash
flutter pub get
```

### Android (`minSdk = 24` y permiso de Internet)
1. En `android/app/build.gradle.kts` (o `build.gradle`):
   ```kotlin
   defaultConfig {
       minSdk = 24 // [RÚBRICA] El enunciado pide API mínimo 24
   }
   ```
2. En `android/app/src/main/AndroidManifest.xml`, justo antes de `<application>`:
   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
   ```

---

## Estructura de carpetas (`lib/`)

```text
lib/
├── config/
│   └── app_config.dart          # URL, nombre app, tabla DB, color, moneda
├── models/
│   ├── product.dart             # Modelo del API (JSON -> Dart)
│   └── cart_item.dart           # Modelo de SQLite (Dart <-> Map)
├── services/
│   └── api_service.dart         # Consumo REST con http
├── database/
│   └── cart_database.dart       # Singleton SQLite (sqflite CRUD)
├── providers/
│   └── cart_provider.dart       # Estado reactivo del carrito (ChangeNotifier)
├── views/
│   ├── home_screen.dart         # Tabs / NavigationBar principal
│   ├── products_screen.dart     # Listado del API
│   ├── product_detail_screen.dart # Detalle + botón Agregar
│   └── cart_screen.dart         # Carrito + +/- cantidad + Eliminar + Total
└── main.dart                    # Arranque + Provider + Tema Material 3
```

---

## 1. `lib/config/app_config.dart` (Un solo lugar para adaptar todo)

```dart
import 'package:flutter/material.dart';

/// Centraliza los valores que más suelen cambiar entre exámenes.
/// [MODIFICAR] Si en el examen te dan otra API u otro nombre de app, empieza aquí.
class AppConfig {
  static const String appName = 'NetStore';

  // [MODIFICAR] Endpoint principal del API REST
  static const String baseUrl = 'https://fakestoreapi.com';
  static const String productsEndpoint = '$baseUrl/products';

  // [MODIFICAR] Nombre del archivo SQLite y de la tabla local
  static const String dbName = 'netstore.db';
  static const int dbVersion = 1; // Sube a 2 si cambias columnas luego de haber ejecutado la app
  static const String cartTable = 'cart_items';

  // [MODIFICAR] Símbolo de moneda y color principal
  static const String currencySymbol = '\$';
  static const Color seedColor = Color(0xFF01284B);
}
```

---

## 2. `lib/models/product.dart` (Modelo del API)

```dart
/// Representa un ítem devuelto por el API REST.
/// [MODIFICAR] Ajusta los atributos y las llaves `json['...']` según tu API.
class Product {
  final int id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String image;
  final double rating;      // En fakestore viene anidado en json['rating']['rate']
  final int ratingCount;    // En fakestore viene anidado en json['rating']['count']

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
    // [MODIFICAR] Si el API NO tiene objeto anidado `rating`, reemplaza estas 2 líneas
    // por ejemplo: `rating: (json['rating'] as num?)?.toDouble() ?? 0.0`
    final ratingMap = json['rating'] as Map<String, dynamic>?;

    return Product(
      id: json['id'] as int,
      title: json['title']?.toString() ?? '',
      // Truco seguro: si el API manda `10` (int) en vez de `10.0` (double), `(as num).toDouble()` no crashea.
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      rating: (ratingMap?['rate'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (ratingMap?['count'] as num?)?.toInt() ?? 0,
    );
  }
}
```

---

## 3. `lib/models/cart_item.dart` (Modelo para SQLite)

```dart
import 'product.dart';

/// Representa un producto guardado en el carrito local (SQLite).
/// [MODIFICAR] Si agregas o quitas columnas en la tabla, actualiza también:
/// 1) este modelo (`toMap` y `fromMap`),
/// 2) el `CREATE TABLE` en `cart_database.dart`.
class CartItem {
  final int productId; // PRIMARY KEY (evita duplicados automáticamente)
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
```

---

## 4. `lib/services/api_service.dart` (Consumo HTTP)

```dart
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
    // con una llave como `results` o `data`, usa en su lugar:
    // final List<dynamic> items = (decoded as Map<String, dynamic>)['results'] as List<dynamic>;

    return items
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
```

---

## 5. `lib/database/cart_database.dart` (Persistencia SQLite Singleton)

```dart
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
        // [MODIFICAR] Si cambias atributos de CartItem, edita estas columnas aquí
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
      // o simplemente desinstala la app del emulador y vuelve a correr.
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
```

---

## 6. `lib/providers/cart_provider.dart` (Estado Reactivo)

```dart
import 'package:flutter/foundation.dart';

import '../database/cart_database.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Administra el estado en memoria del carrito y lo sincroniza con SQLite.
/// Cada vez que llama a `notifyListeners()`, las pantallas que usan
/// `context.watch<CartProvider>()` se redibujan automáticamente.
class CartProvider extends ChangeNotifier {
  final CartDatabase _db = CartDatabase.instance;

  List<CartItem> _items = [];
  List<CartItem> get items => List.unmodifiable(_items);

  /// Cantidad total de unidades (ideal para el Badge del tab Carrito).
  int get totalItemsCount =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  /// Monto total a pagar (suma de price * quantity de cada ítem).
  double get totalPrice =>
      _items.fold(0.0, (sum, item) => sum + item.subtotal);

  /// Carga el carrito persistido al abrir la app.
  Future<void> loadCart() async {
    _items = await _db.getAllItems();
    notifyListeners();
  }

  /// Agrega un producto (o suma +1 si ya estaba en el carrito).
  Future<void> addProduct(Product product) async {
    await _db.addOrIncrement(CartItem.fromProduct(product));
    await loadCart();
  }

  /// Suma +1 a un item existente en el carrito.
  Future<void> incrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity + 1);
    await loadCart();
  }

  /// Resta -1 a un item (si llega a 0, se elimina de SQLite).
  Future<void> decrementItem(CartItem item) async {
    await _db.updateQuantity(item.productId, item.quantity - 1);
    await loadCart();
  }

  /// Elimina completamente un item del carrito.
  Future<void> removeItem(int productId) async {
    await _db.deleteItem(productId);
    await loadCart();
  }

  /// Vacía todo el carrito.
  Future<void> clear() async {
    await _db.clearCart();
    await loadCart();
  }
}
```

---

## 7. `lib/views/home_screen.dart` (Navegación Principal)

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/cart_provider.dart';
import 'cart_screen.dart';
import 'products_screen.dart';

/// Pantalla principal con 2 pestañas: Productos y Carrito.
/// [MODIFICAR] Si el examen pide TabBar arriba en vez de NavigationBar abajo,
/// cambia `Scaffold` por `DefaultTabController(length: 2, child: Scaffold(appBar: AppBar(bottom: TabBar(...)), body: TabBarView(...)))`.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // [MODIFICAR] Si agregas una 3ra pestaña (ej. Favoritos o Perfil), añádela aquí y en `destinations`
  final List<Widget> _screens = const [
    ProductsScreen(),
    CartScreen(),
  ];

  final List<String> _titles = const [
    AppConfig.appName,
    'Carrito de Compras',
  ];

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().totalItemsCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Productos',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart),
            ),
            label: 'Carrito',
          ),
        ],
      ),
    );
  }
}
```

---

## 8. `lib/views/products_screen.dart` (Listado del API)

```dart
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import 'product_detail_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late final Future<List<Product>> _productsFuture;

  @override
  void initState() {
    super.initState();
    // Llamamos al API una sola vez al crear la pantalla (no dentro de build)
    _productsFuture = ApiService().fetchProducts();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error al cargar productos:\n${snapshot.error}'),
            ),
          );
        }

        final products = snapshot.data ?? [];
        if (products.isEmpty) {
          return const Center(child: Text('No hay productos disponibles.'));
        }

        // [MODIFICAR] Si piden cuadrícula en vez de lista, cambia ListView.builder por GridView.builder
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: SizedBox(
                  width: 64,
                  height: 64,
                  child: Image.network(
                    product.image,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image_outlined),
                  ),
                ),
                title: Text(
                  product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${AppConfig.currencySymbol}${product.price.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(product: product),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
```

---

## 9. `lib/views/product_detail_screen.dart` (Detalle + Agregar al Carrito)

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del Producto')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: SizedBox(
                height: 220,
                child: Image.network(
                  product.image,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image_outlined, size: 64),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // [MODIFICAR] Categoría
            Chip(label: Text(product.category)),
            const SizedBox(height: 8),

            // Nombre
            Text(
              product.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),

            // Precio + Rating
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${AppConfig.currencySymbol}${product.price.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 20),
                    const SizedBox(width: 4),
                    Text('${product.rating} (${product.ratingCount})'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Descripción
            Text(
              'Descripción',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(product.description),
            const SizedBox(height: 24),

            // Botón Agregar al Carrito
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  // `context.read` porque aquí ejecutamos una acción (no redibujamos esta vista)
                  await context.read<CartProvider>().addProduct(product);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Producto agregado al carrito'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Agregar al carrito'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

## 10. `lib/views/cart_screen.dart` (Carrito + Cantidades + Eliminar + Total)

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/cart_provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    if (cart.items.isEmpty) {
      return const Center(
        child: Text('Tu carrito está vacío.'),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: cart.items.length,
            itemBuilder: (context, index) {
              final item = cart.items[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: Image.network(
                          item.image,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${AppConfig.currencySymbol}${item.price.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () => cart.decrementItem(item),
                                ),
                                Text('${item.quantity}'),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () => cart.incrementItem(item),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => cart.removeItem(item.productId),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Barra fija inferior con el Total a pagar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total a pagar:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '${AppConfig.currencySymbol}${cart.totalPrice.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
```

---

## 11. `lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'providers/cart_provider.dart';
import 'views/home_screen.dart';

void main() async {
  // Necesario antes de inicializar SQLite u otros plugins en `main()`
  WidgetsFlutterBinding.ensureInitialized();

  // Cargamos el carrito guardado desde SQLite antes de renderizar
  final cartProvider = CartProvider();
  await cartProvider.loadCart();

  runApp(
    ChangeNotifierProvider.value(
      value: cartProvider,
      child: const NetStoreApp(),
    ),
  );
}

class NetStoreApp extends StatelessWidget {
  const NetStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppConfig.seedColor),
      ),
      home: const HomeScreen(),
    );
  }
}
```

---

## Guía de modificación rápida (si el examen cambia algo)

| Si en el examen te cambian... | Qué archivo tocar | Qué cambiar |
| :--- | :--- | :--- |
| **La URL del API** | `lib/config/app_config.dart` | `baseUrl` y `productsEndpoint` |
| **El JSON viene envuelto** (`{ "results": [...] }`) | `lib/services/api_service.dart` | Descomentar Caso B y cambiar `'results'` |
| **Los campos del producto** (ej. libros, películas, personajes) | `lib/models/product.dart` | Atributos + `fromJson` |
| **Qué se guarda en SQLite** (ej. `author`, `rating`) | `lib/models/cart_item.dart` + `lib/database/cart_database.dart` | Agregar campo en `toMap`/`fromMap` + columna en `CREATE TABLE` + subir `dbVersion` |
| **Navegación arriba (`TabBar`) en vez de abajo** | `lib/views/home_screen.dart` | Usar `DefaultTabController` + `TabBar` + `TabBarView` |
| **Grid de 2 columnas en vez de lista** | `lib/views/products_screen.dart` | Reemplazar `ListView.builder` por `GridView.builder` |
| **Botón "Vaciar carrito"** | `lib/views/cart_screen.dart` | Llamar a `cart.clear()` (ya está listo en `CartProvider`) |
| **Color principal / moneda / título** | `lib/config/app_config.dart` | `seedColor`, `currencySymbol`, `appName` |
