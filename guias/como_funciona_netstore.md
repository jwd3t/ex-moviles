# Cómo funciona `netstore_template` por dentro (Explicado fácil)

> Piensa en la app como un **restaurante**:
> - **`views/` (Pantallas):** son los **meseros** (solo muestran cosas y reciben clics, no cocinan).
> - **`providers/` (Estado):** es el **jefe de cocina** (guarda la lista actual en memoria y avisa a los meseros cuando algo cambia con `notifyListeners()`).
> - **`services/` y `database/`:** son los **proveedores** (`ApiService` trae datos de Internet; `CartDatabase` y `FavoritesDatabase` guardan en el celular con SQLite).
> - **`models/`:** son las **cajas con forma fija** (`Product`, `CartItem`) para que todos hablen el mismo idioma.
> - **`config/app_config.dart`:** es el **tablero de control** (URLs, colores e interruptores `true`/`false`).

---

## 1. Mapa general de toda la app

```mermaid
flowchart TD
    MAIN["main.dart (Arranque)"] -->|"1. Carga carrito guardado"| CP["CartProvider (Memoria)"]
    MAIN -->|"2. Carga favoritos guardados"| FP["FavoritesProvider (Memoria)"]
    MAIN -->|"3. Lee enableLogin"| CFG["AppConfig (Switches y URLs)"]
    MAIN -->|"true"| LOGIN["LoginScreen"]
    MAIN -->|"false"| HOME["HomeScreen (Barra inferior)"]
    LOGIN -->|"Login OK"| HOME

    HOME -->|"Tab 1"| PROD["ProductsScreen (Lista + Buscador + Chips)"]
    HOME -->|"Tab 2 (si enableFavorites)"| FAV["FavoritesScreen (Lista favoritos)"]
    HOME -->|"Tab 3 + Badge"| CART["CartScreen (Carrito + Total)"]

    PROD -->|"Al tocar un producto"| DET["ProductDetailScreen (Detalle)"]
    FAV -->|"Al tocar un favorito"| DET

    PROD -->|"Pide productos al iniciar"| API["ApiService (http.get)"]
    API -->|"Lee productsEndpoint"| CFG
    API -->|"Convierte JSON con fromJson()"| MPROD["Model: Product"]

    DET -->|"Boton Agregar"| CP
    CART -->|"Botones +, -, Borrar"| CP
    CP -->|"Lee / Escribe SQL"| CDB["CartDatabase (netstore.db)"]
    CP -->|"notifyListeners() redibuja"| HOME
    CP -->|"notifyListeners() redibuja"| CART

    PROD -->|"Tocar corazon"| FP
    DET -->|"Tocar corazon"| FP
    FAV -->|"Tocar corazon"| FP
    FP -->|"Lee / Escribe SQL"| FDB["FavoritesDatabase (favorites.db)"]
    FP -->|"notifyListeners() redibuja"| FAV
```

---

## 2. Flujo A: Traer productos de Internet (API → Pantalla)

```mermaid
flowchart LR
    A["ProductsScreen.initState()"] -->|"llama 1 sola vez"| B["ApiService.fetchProducts()"]
    B -->|"http.get(AppConfig.productsEndpoint)"| C["Internet: fakestoreapi.com"]
    C -->|"bota texto JSON"| D["jsonDecode(response.body)"]
    D -->|"cada objeto pasa por"| E["Product.fromJson(json)"]
    E -->|"bota List de Product"| F["FutureBuilder"]
    F -->|"filtra por _query y _selectedCategory"| G["ListView.builder (Tarjetas)"]
```

**Qué pasa si en el examen te cambian la API:**
1. Cambias la URL en `AppConfig.productsEndpoint`.
2. Si el JSON viene como `{"results": [...]}` en vez de `[...]`, cambias 1 línea en `ApiService.fetchProducts()`.
3. Cambias los nombres de las llaves `json['...']` en `Product.fromJson()`.

---

## 3. Flujo B: Agregar al carrito y guardarlo en SQLite

```mermaid
sequenceDiagram
    participant U as Usuario
    participant DET as ProductDetailScreen
    participant CP as CartProvider
    participant DB as CartDatabase (SQLite)
    participant CART as CartScreen y Badge

    U->>DET: Toca "Agregar al carrito"
    DET->>CP: context.read().addProduct(product)
    CP->>DB: addOrIncrement(CartItem.fromProduct(product))
    Note over DB: Busca si productId ya existe.<br/>Si existe: quantity + 1.<br/>Si no existe: INSERT.
    CP->>DB: getAllItems()
    DB-->>CP: Bota List de CartItem actualizados
    CP->>CART: notifyListeners()
    Note over CART: CartScreen y el numerito del Badge<br/>se redibujan solos porque usan context.watch()
```

---

## 4. Qué agarra y qué bota cada función clave

| Archivo | Función | Qué agarra (Entrada) | Qué hace por dentro | Qué bota (Salida) |
| :--- | :--- | :--- | :--- | :--- |
| `product.dart` | `Product.fromJson(json)` | Un `Map` del JSON del API | Saca `id`, `title`, `price`, `image`, `rating`, etc. | Un objeto `Product` |
| `cart_item.dart` | `CartItem.fromProduct(p)` | Un `Product` | Copia solo `id`, `title`, `price`, `image` + `quantity = 1` | Un objeto `CartItem` |
| `cart_item.dart` | `toMap()` / `fromMap()` | `CartItem` ↔ `Map` | Traduce el objeto para que SQLite lo entienda y viceversa | `Map` / `CartItem` |
| `api_service.dart` | `fetchProducts()` | Nada (lee URL de `AppConfig`) | Hace `http.get` → `jsonDecode` → `Product.fromJson` | `Future<List<Product>>` |
| `cart_database.dart` | `addOrIncrement(item)` | Un `CartItem` | Consulta `WHERE productId = ?`. Si existe suma +1; si no, hace `INSERT` | Guarda en `netstore.db` |
| `cart_database.dart` | `getAllItems()` | Nada | Hace `SELECT * FROM cart_items` y traduce cada fila con `fromMap` | `Future<List<CartItem>>` |
| `cart_database.dart` | `deleteItem(productId)` | Un `int` (`productId`) | Hace `DELETE FROM cart_items WHERE productId = ?` | Borra la fila en SQLite |
| `cart_provider.dart` | `addProduct(product)` | Un `Product` | Llama a `CartDatabase`, vuelve a leer la lista y dispara `notifyListeners()` | Actualiza `items`, `totalPrice` y redibuja la UI |
| `cart_provider.dart` | `totalPrice` (getter) | Nada (usa `_items`) | Suma `item.price * item.quantity` de todos los productos | Un `double` (ej. `125.50`) |
| `favorites_provider.dart` | `toggleFavorite(product)` | Un `Product` | Si ya estaba en `favorites.db` lo borra; si no, lo inserta + `notifyListeners()` | Cambia el corazón y actualiza `FavoritesScreen` |

---

## 5. Regla de oro para entender `Provider` (3 palabras)

1. **`context.read<CartProvider>()`** → *"Solo quiero ejecutar una orden"* (dentro de un `onPressed` de un botón).
2. **`context.watch<CartProvider>()`** → *"Quiero quedarme mirando y redibujar esta pantalla cada vez que cambie"* (en `build()` de `CartScreen` o del `Badge`).
3. **`notifyListeners()`** → *"¡Hey pantallas que me están mirando (`watch`), ya cambié, redibújense!"* (dentro de `CartProvider`).

*(En **BLoC/Cubit**, es exactamente lo mismo, solo cambian 2 nombres: `notifyListeners()` se llama **`emit(items)`** y `context.watch` se escribe con **`BlocBuilder`**.)*
