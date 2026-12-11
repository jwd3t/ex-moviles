# Plantillas Examen Final — Aplicaciones Móviles (`1ACC0238`)

Colección de 4 proyectos Flutter listos para adaptar (`http` + `fakestoreapi.com/products` + carrito persistente en SQLite), más guías rápidas de estudio (incluyendo **iOS nativo SwiftUI + SQLite3**).

## Proyectos

| Carpeta | Persistencia | Estado / Patrón | DB | Estado |
| :--- | :--- | :--- | :--- | :--- |
| `netstore_template/` | `sqflite` | `Provider` (MVVM) | `lib/database/cart_database.dart` | `lib/providers/cart_provider.dart` |
| `netstore_sqflite_bloc/` | `sqflite` | `BLoC` (`Cubit`) | `lib/database/cart_database.dart` | `lib/cubits/cart_cubit.dart` |
| `netstore_drift_mvvm/` | `drift` (ORM) | `Provider` (MVVM) | `lib/database/app_database.dart` | `lib/providers/cart_provider.dart` |
| `netstore_drift_bloc/` | `drift` (ORM) | `BLoC` (`Cubit`) | `lib/database/app_database.dart` | `lib/cubits/cart_cubit.dart` |

## Guías (`guias/`)

- `acordeon_examen_final.md` — Resumen ultra corto de los 4 casos (`sqflite`/`drift` × `Provider`/`BLoC` + iOS).
- `guia_examen_final_ios.md` — Guía completa **iOS nativo (SwiftUI + MVVM + SQLite3 + URLSession)**.
- `plantilla_netstore_flutter.md` — Explicación detallada de cada archivo y cómo modificarlo (`[MODIFICAR]`).
- `Dtabase IOS.txt` — `DatabaseManager` oficial de clase (`SQLite3` en Swift).
- `extras_rapidos.md` — Buscador, filtro por categoría, favoritos locales (`sqflite`) y login (`http.post` + `shared_preferences`), listos para copiar solo si los piden.

## Cómo usar en Mac + iOS Simulator

```bash
git clone https://github.com/jwd3t/ex-moviles.git
cd ex-moviles/<carpeta-elegida>
flutter pub get
flutter run
```

> **Si usas `drift` y cambias columnas de la tabla:**
> ```bash
> dart run build_runner build
> ```
