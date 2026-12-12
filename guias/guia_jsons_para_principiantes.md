# Guía de JSON para Dummies (Sin saber programar)

> **Paso 0 (SIEMPRE):** Copia la URL del API que te den en el examen, **pégala en el navegador (Chrome / Safari)** y mira el texto que aparece. No te asustes: solo tienes que mirar **los primeros caracteres** y copiar la plantilla de abajo.

---

## Paso 1: ¿Con qué empieza el texto en el navegador?

### Caso A: Empieza con corchete **`[`**
Ejemplo:
```json
[
  { "id": 1, "title": "Mochila", "price": 50 }
]
```
**Qué hacer:** **NO cambies nada** en `lib/services/api_service.dart`. Ya viene listo para esto:
```dart
final List<dynamic> items = decoded as List<dynamic>;
```

---

### Caso B: Empieza con llave **`{`** y adentro hay un corchete **`[`**
Ejemplo:
```json
{
  "products": [
    { "id": 1, "title": "Laptop" }
  ]
}
```
*(A veces la palabra antes del `[` es `"results"`, `"data"`, `"drinks"`, `"meals"`, `"items"` o `"products"`.)*

**Qué hacer:** En `lib/services/api_service.dart`:
1. Borra (o comenta con `//`) la línea `final List<dynamic> items = decoded as List<dynamic>;`
2. Pega esta línea cambiando **`products`** por la palabra exacta que viste en el navegador:
```dart
final List<dynamic> items = (decoded as Map<String, dynamic>)['products'] as List<dynamic>;
```

---

### Caso C: Empieza con llave **`{`** y NO hay ninguna lista de productos (es 1 solo objeto)
Ejemplo (cuando buscas 1 cosa por ID):
```json
{
  "id": 1,
  "title": "Laptop",
  "price": 500
}
```
**Qué hacer:** En `lib/services/api_service.dart`, reemplaza las líneas de `items` por:
```dart
final item = Product.fromJson(decoded as Map<String, dynamic>);
return [item];
```
*(Así lo mete dentro de una lista de 1 solo elemento y todas tus pantallas siguen funcionando igual sin tocar nada.)*

---

## Paso 2: Cómo cambiar los campos en `lib/models/product.dart`

Mira **un solo bloque** `{ ... }` en el navegador y usa esta tabla para copiar y pegar dentro de `Product.fromJson`:

| Lo que ves en el navegador | Qué significa | Qué pegas en `fromJson` (cambia `CAMPO`) |
| :--- | :--- | :--- |
| `"name": "Pikachu"` | Texto (tiene comillas) | `json['name']?.toString() ?? ''` |
| `"id": 25` | Número entero | `(json['id'] as num?)?.toInt() ?? 0` |
| `"price": 19.99` o `"price": 20` | Número / precio | `(json['price'] as num?)?.toDouble() ?? 0.0` |
| `"image": "https://..."` | Link de foto | `json['image']?.toString() ?? ''` |
| `"rating": { "rate": 4.5 }` | Dato dentro de otro dato | `final r = json['rating'] as Map<String, dynamic>?;`<br>y luego `(r?['rate'] as num?)?.toDouble() ?? 0.0` |
| `"tags": ["a", "b"]` | Lista de textos | `(json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? []` |

> **TRUCO SALVAVIDAS:**  
> No borres los campos `id`, `title`, `price`, `image`, `category`, `description`, `rating`, `ratingCount` de `Product` si no tienes tiempo de editar todas las pantallas.  
> **Solo cambia el lado derecho (`json['...']`)** por el nombre real que trae tu API:
> - Si tu API trae `"name"` en vez de `"title"` → escribe `title: json['name']?.toString() ?? '',`
> - Si tu API **NO** tiene `description` → escribe `description: '',`
> - Si tu API **NO** tiene `category` → escribe `category: '',`
> - Si tu API **NO** tiene `rating` → escribe `rating: 0.0,` y `ratingCount: 0,`
>
> **Con eso la app entera sigue compilando y funcionando en 2 minutos.**

---

## Paso 3: Si te sale un error rojo al correr (Arreglo en 5 segundos)

| Error rojo en consola | Qué pasó | Solución |
| :--- | :--- | :--- |
| `type '_Map<String, dynamic>' is not a subtype of type 'List<dynamic>'` | El JSON empieza con `{` (Caso B o C), no con `[` | Aplica el **Caso B** en `api_service.dart` |
| `type 'int' is not a subtype of type 'double'` | El API mandó `20` en vez de `20.0` | Usa `(json['campo'] as num?)?.toDouble() ?? 0.0` |
| `type 'Null' is not a subtype of type 'String'` | Un campo vino vacío o escribiste mal el nombre de la llave | Revisa mayúsculas/minúsculas y agrega `?.toString() ?? ''` |
| `SocketException` / `No internet` | Falta permiso o URL mal escrita | Revisa `INTERNET` en `AndroidManifest.xml` y que la URL empiece con `https://` |
| `No image` / ícono roto | El link de la foto es nulo o no carga | No pasa nada, ya tenemos `errorBuilder` para que la app no se caiga |
