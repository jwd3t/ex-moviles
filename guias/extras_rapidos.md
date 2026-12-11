# Extras Rápidos y Modulares (Copiar solo si lo piden)

> **Idea clave:** Ninguno de estos extras está metido a la fuerza en los 4 proyectos base para que no te estorben. Si en el examen te piden alguno, **solo agregas el bloque correspondiente**; si no lo piden, **no tocas nada** (o borras el archivo `login_screen.dart` y quitas la línea en `main.dart`).

---

## 1. Buscador en tiempo real (`Search`) — *10 segundos*

**Dónde:** `lib/views/products_screen.dart`  
**Cómo quitarlo:** borra `_query`, el `TextField` y la variable `filtered`.

```dart
// 1. Dentro de _ProductsScreenState:
String _query = '';

// 2. Dentro del builder del FutureBuilder, justo después de `final products = snapshot.data ?? [];`:
final filtered = products.where((p) {
  return p.title.toLowerCase().contains(_query.toLowerCase());
}).toList();

// 3. Envuelve el ListView.builder en un Column:
return Column(
  children: [
    Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: TextField(
        decoration: const InputDecoration(
          hintText: 'Buscar producto...',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
        onChanged: (value) => setState(() => _query = value),
      ),
    ),
    Expanded(
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: filtered.length, // <-- usa filtered en vez de products
        itemBuilder: (context, index) {
          final product = filtered[index]; // <-- usa filtered
          // ... tu mismo Card de siempre ...
          return Card(child: ListTile(title: Text(product.title)));
        },
      ),
    ),
  ],
);
```

---

## 2. Filtro por categoría (`FilterChip`) — *15 segundos*

**Dónde:** `lib/views/products_screen.dart` (se combina perfecto con el buscador).  
**Cómo quitarlo:** borra `_selectedCategory` y el `SingleChildScrollView` de chips.

```dart
// 1. Dentro de _ProductsScreenState:
String _selectedCategory = 'Todos';

// 2. Extrae categorías únicas desde el API:
final categories = ['Todos', ...{for (final p in products) p.category}];

// 3. Filtra por búsqueda + categoría:
final filtered = products.where((p) {
  final matchesSearch = p.title.toLowerCase().contains(_query.toLowerCase());
  final matchesCategory =
      _selectedCategory == 'Todos' || p.category == _selectedCategory;
  return matchesSearch && matchesCategory;
}).toList();

// 4. Barra horizontal de chips (arriba del Expanded):
SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  child: Row(
    children: categories.map((cat) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(
          label: Text(cat),
          selected: _selectedCategory == cat,
          onSelected: (_) => setState(() => _selectedCategory = cat),
        ),
      );
    }).toList(),
  ),
)
```

---

## 3. Favoritos locales (`sqflite`) — *Archivo independiente*

> **Truco:** Favoritos es **igual que el carrito pero más fácil** (no tiene `quantity` ni `total`).  
> Si en el examen **solo** piden favoritos y no carrito, reutiliza `CartDatabase` y borra `+` / `-` y el total.  
> Si piden **ambos** (carrito + favoritos), agrega este archivo en `lib/database/favorites_database.dart`.

```dart
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/product.dart';

class FavoritesDatabase {
  FavoritesDatabase._internal();
  static final FavoritesDatabase instance = FavoritesDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), 'favorites.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE favorites (
            id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            price REAL NOT NULL,
            image TEXT NOT NULL,
            category TEXT NOT NULL,
            description TEXT NOT NULL,
            rating REAL NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<List<int>> getFavoriteIds() async {
    final db = await database;
    final rows = await db.query('favorites', columns: ['id']);
    return rows.map((r) => r['id'] as int).toList();
  }

  Future<bool> isFavorite(int id) async {
    final db = await database;
    final rows = await db.query(
      'favorites',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Si ya está en favoritos lo quita; si no está, lo agrega.
  Future<bool> toggleFavorite(Product product) async {
    final db = await database;
    final exists = await isFavorite(product.id);
    if (exists) {
      await db.delete('favorites', where: 'id = ?', whereArgs: [product.id]);
      return false; // Ahora NO es favorito
    } else {
      await db.insert(
        'favorites',
        {
          'id': product.id,
          'title': product.title,
          'price': product.price,
          'image': product.image,
          'category': product.category,
          'description': product.description,
          'rating': product.rating,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true; // Ahora SÍ es favorito
    }
  }
}
```

### Botón de corazón rápido en `ListTile` o `ProductDetailScreen`:
```dart
IconButton(
  icon: Icon(
    isFav ? Icons.favorite : Icons.favorite_border,
    color: isFav ? Colors.red : null,
  ),
  onPressed: () async {
    await FavoritesDatabase.instance.toggleFavorite(product);
    // Refresca tu estado / lista con setState o notifyListeners/emit
  },
)
```

---

## 4. Login simple + `shared_preferences` (Opcional)

> **Cómo activarlo:** crea `lib/views/login_screen.dart` y cambia en `main.dart` `home: const HomeScreen()` por `home: const LoginScreen()`.  
> **Cómo borrarlo:** elimina `lib/views/login_screen.dart` y vuelve a poner `home: const HomeScreen()`.

Si piden recordar sesión, agrega en `pubspec.yaml`:
```yaml
shared_preferences: ^2.3.2
```

### `lib/views/login_screen.dart`
```dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // [MODIFICAR] Credenciales de prueba de fakestoreapi.com/auth/login:
  // username: mor_2314   password: 83r5^_
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    final username = _userController.text.trim();
    final password = _passController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = 'Completa usuario y contraseña');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // [MODIFICAR] Cambia el endpoint o las llaves del body según tu API
      final res = await http.post(
        Uri.parse('https://fakestoreapi.com/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        // Si usas shared_preferences para guardar el token:
        // final token = jsonDecode(res.body)['token'];
        // final prefs = await SharedPreferences.getInstance();
        // await prefs.setString('auth_token', token);

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        setState(() => _error = 'Credenciales inválidas (${res.statusCode})');
      }
    } catch (e) {
      setState(() => _error = 'Error de red: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _userController.dispose();
    _passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Iniciar Sesión')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _userController,
              decoration: const InputDecoration(
                labelText: 'Usuario / Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Ingresar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```
