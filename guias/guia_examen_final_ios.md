# Guía de Estudio — Examen Final Práctico (iOS SwiftUI + SQLite3 + Networking)

> **Curso:** Aplicaciones para Dispositivos Móviles (`1ACC0238` - UPC)  
> **Fuentes analizadas:**
> - Grabación de clase: [grabacion_clase.MP4](file:///c:/Users/juan/Desktop/AplicacionesMoviles/Examen_final_practica/grabacion_clase.MP4) (`semana15_ios`, 51 min)
> - Persistencia local iOS: [1ACC0238-iOS Local Data Persistence in iOS.md](file:///c:/Users/juan/Desktop/AplicacionesMoviles/02_MATERIALES_Y_CLASES/Unidad%204%20_%20Aprendizaje%20Continuo%20&%20Complementary%20Topics/Semana%2014%20_%20Networking%20in%20iOS%20&%20Local%20Data%20Persistance%20in%20iOS/Recursos%20de%20aprendizaje/1ACC0238-iOS%20Local%20Data%20Persistence%20in%20iOS.md)
> - Networking iOS: [1ACC0238-iOS Networking iOS.md](file:///c:/Users/juan/Desktop/AplicacionesMoviles/02_MATERIALES_Y_CLASES/Unidad%204%20_%20Aprendizaje%20Continuo%20&%20Complementary%20Topics/Semana%2014%20_%20Networking%20in%20iOS%20&%20Local%20Data%20Persistance%20in%20iOS/Recursos%20de%20aprendizaje/1ACC0238-iOS%20Networking%20iOS.md)

---

## 1. Arquitectura vista en clase (`semana15_ios`: MVVM + SQLite3)

En la clase grabada, el profesor construyó una app nativa de iOS con **SwiftUI + MVVM + SQLite3** (`import SQLite3`, nativo sin dependencias externas).

```mermaid
flowchart LR
    CV["ContentView (Registro)"] -->|"@StateObject vm"| VM["UsuarioViewModel (ObservableObject)"]
    LV["ListUsers (Listado/Eliminar)"] -->|"@ObservedObject vm"| VM
    EV["EditUserView (Editar - Práctica)"] -->|"@ObservedObject vm"| VM
    VM -->|"@Published usuarios"| LV
    VM -->|"DatabaseManager.shared"| DB["DatabaseManager (SQLite3)"]
    DB -->|"SQL CRUD"| FILE[("db.sqlite en DocumentDirectory")]
```

### Estructura de carpetas en Xcode
```text
semana15_ios/
├── database/
│   └── DatabaseManager.swift   # Singleton SQLite3 (open, createTable, CRUD)
├── models/
│   └── Usuario.swift           # struct Usuario: Identifiable
├── viewmodels/
│   └── UsuarioViewModel.swift  # ObservableObject + @Published
├── views/
│   ├── ListUsers.swift         # List + ForEach + Eliminar + Navegar a Editar
│   └── EditUserView.swift      # (Dejado de práctica por el profe)
└── ContentView.swift           # Formulario de registro + NavigationLink
```

---

## 2. Código Completo de Clase (Listo para Replicar)

### 2.1 Modelo — `models/Usuario.swift`
> **Clave de examen:** Debe conformar `Identifiable` para usarse directo en `ForEach(vm.usuarios)` sin pasar `id: \.self`. El `id` es `Int32` porque la API C de SQLite (`sqlite3_column_int` / `sqlite3_bind_int`) trabaja con enteros de 32 bits.

```swift
import Foundation

struct Usuario: Identifiable {
    var id: Int32 = 0
    var nombre: String
    var correo: String
    var distrito: String
}
```

---

### 2.2 Base de Datos — `database/DatabaseManager.swift`
> **Clave de examen:**
> - `SQLITE_OK`: la operación / preparación de sentencia salió bien.
> - `SQLITE_DONE`: `CREATE`, `INSERT`, `UPDATE`, `DELETE` terminó correctamente.
> - `SQLITE_ROW`: `SELECT` devolvió una fila (se usa en un `while`).
> - **Siempre** cerrar con `sqlite3_finalize(statement)` para evitar fugas de memoria o bloqueos.
> - En `sqlite3_bind_text`, el índice de los `?` **empieza en 1** (en `sqlite3_column_*`, las columnas **empiezan en 0**).

```swift
import SQLite3
import Foundation

class DatabaseManager {
    // Instancia Singleton
    static let shared = DatabaseManager()
    
    // Variable de conexión SQLite
    var db: OpaquePointer?
    
    // Para copiar strings de forma segura en C
    private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    
    private init() {
        openDatabase()
        createTable()
    }
    
    func getDatabasePath() -> String {
        let documentDirectory = try! FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: false
        )
        return documentDirectory
            .appendingPathComponent("db.sqlite")
            .path
    }
    
    func openDatabase() {
        let path = getDatabasePath()
        if sqlite3_open(path, &db) == SQLITE_OK {
            print("Base de datos abierta en: \(path)")
        } else {
            print("Error al abrir la base de datos")
        }
    }
    
    func createTable() {
        let createTableQuery = """
        CREATE TABLE IF NOT EXISTS usuario(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT,
            correo TEXT,
            distrito TEXT
        );
        """
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, createTableQuery, -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_DONE {
                print("Tabla creada")
            }
        }
        sqlite3_finalize(statement)
    }
    
    // CREATE
    func insertarUsuario(_ usuario: Usuario) {
        let query = "INSERT INTO usuario (nombre, correo, distrito) VALUES (?, ?, ?)"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (usuario.nombre as NSString).utf8String, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, (usuario.correo as NSString).utf8String, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, (usuario.distrito as NSString).utf8String, -1, SQLITE_TRANSIENT)
            
            if sqlite3_step(statement) == SQLITE_DONE {
                print("Usuario registrado")
            }
        }
        sqlite3_finalize(statement)
    }
    
    // READ
    func obtenerUsuarios() -> [Usuario] {
        let query = "SELECT id, nombre, correo, distrito FROM usuario"
        var statement: OpaquePointer?
        var lista: [Usuario] = []
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = sqlite3_column_int(statement, 0)
                let nombre = String(cString: sqlite3_column_text(statement, 1))
                let correo = String(cString: sqlite3_column_text(statement, 2))
                let distrito = String(cString: sqlite3_column_text(statement, 3))
                lista.append(Usuario(id: id, nombre: nombre, correo: correo, distrito: distrito))
            }
        }
        sqlite3_finalize(statement)
        return lista
    }
    
    // DELETE
    func eliminarUsuario(id: Int32) {
        let query = "DELETE FROM usuario WHERE id = ?"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, id)
            if sqlite3_step(statement) == SQLITE_DONE {
                print("Usuario eliminado")
            }
        }
        sqlite3_finalize(statement)
    }
    
    // UPDATE
    func actualizarUsuario(_ usuario: Usuario) {
        let query = "UPDATE usuario SET nombre = ?, correo = ?, distrito = ? WHERE id = ?"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (usuario.nombre as NSString).utf8String, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, (usuario.correo as NSString).utf8String, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, (usuario.distrito as NSString).utf8String, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 4, usuario.id)
            
            if sqlite3_step(statement) == SQLITE_DONE {
                print("Usuario actualizado")
            }
        }
        sqlite3_finalize(statement)
    }
}
```

---

### 2.3 ViewModel — `viewmodels/UsuarioViewModel.swift`
> **Clave de examen:** Después de cada operación que modifica la BD (`agregar`, `eliminar`, `actualizar`), llama a `cargarUsuarios()` para refrescar el `@Published var usuarios` y que SwiftUI redibuje la vista automáticamente.

```swift
import Foundation
import Combine

class UsuarioViewModel: ObservableObject {
    @Published var usuarios: [Usuario] = []
    
    func cargarUsuarios() {
        usuarios = DatabaseManager.shared.obtenerUsuarios()
    }
    
    func agregarUsuario(_ usuario: Usuario) {
        DatabaseManager.shared.insertarUsuario(usuario)
        cargarUsuarios()
    }
    
    func eliminarUsuario(id: Int32) {
        DatabaseManager.shared.eliminarUsuario(id: id)
        cargarUsuarios()
    }
    
    func actualizarUsuario(_ usuario: Usuario) {
        DatabaseManager.shared.actualizarUsuario(usuario)
        cargarUsuarios()
    }
}
```

---

### 2.4 Vista de Registro — `ContentView.swift`

```swift
import SwiftUI

struct ContentView: View {
    @StateObject var vm = UsuarioViewModel()
    
    @State var nombre = ""
    @State var correo = ""
    @State var distrito = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 15) {
                TextField("Nombre", text: $nombre)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                TextField("Correo", text: $correo)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                
                TextField("Distrito", text: $distrito)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button("Registrar Usuario") {
                    let nuevo = Usuario(
                        nombre: nombre,
                        correo: correo,
                        distrito: distrito
                    )
                    vm.agregarUsuario(nuevo)
                    nombre = ""
                    correo = ""
                    distrito = ""
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
                
                NavigationLink("Ver Usuarios", destination: ListUsers(vm: vm))
                    .padding()
                
                Spacer()
            }
            .padding()
            .navigationTitle("Registro")
        }
    }
}
```

---

### 2.5 Vista de Listado + Eliminar + Navegar a Editar — `views/ListUsers.swift`

```swift
import SwiftUI

struct ListUsers: View {
    @ObservedObject var vm: UsuarioViewModel
    
    var body: some View {
        List {
            ForEach(vm.usuarios) { usuario in
                HStack {
                    NavigationLink(destination: EditUserView(vm: vm, usuario: usuario)) {
                        VStack(alignment: .leading) {
                            Text(usuario.nombre)
                                .font(.headline)
                            Text(usuario.correo)
                            Text(usuario.distrito)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    Button {
                        vm.eliminarUsuario(id: usuario.id)
                    } label: {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                    .buttonStyle(BorderlessButtonStyle()) // Evita que el tap dispare el NavigationLink
                }
            }
        }
        .onAppear {
            vm.cargarUsuarios()
        }
        .navigationTitle("Usuarios")
    }
}
```

> [!TIP]
> **Truco de examen dentro de un `List`:** Si pones un `Button` dentro de una fila que también tiene `NavigationLink` (o varios botones en el mismo `HStack`), agrega `.buttonStyle(BorderlessButtonStyle())` al botón para que SwiftUI no active toda la fila al presionarlo.

---

## 3. Lo que el profe dejó de práctica: `views/EditUserView.swift`

En el minuto ~43 del video el profesor dijo: *"El editar les dejo para que se diviertan"*. Así se implementa limpio en 25 líneas:

```swift
import SwiftUI

struct EditUserView: View {
    @ObservedObject var vm: UsuarioViewModel
    let usuario: Usuario
    
    @State private var nombre: String
    @State private var correo: String
    @State private var distrito: String
    
    @Environment(\.dismiss) private var dismiss
    
    init(vm: UsuarioViewModel, usuario: Usuario) {
        self.vm = vm
        self.usuario = usuario
        _nombre = State(initialValue: usuario.nombre)
        _correo = State(initialValue: usuario.correo)
        _distrito = State(initialValue: usuario.distrito)
    }
    
    var body: some View {
        VStack(spacing: 15) {
            TextField("Nombre", text: $nombre)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            TextField("Correo", text: $correo)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            TextField("Distrito", text: $distrito)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            Button("Guardar Cambios") {
                let actualizado = Usuario(
                    id: usuario.id,
                    nombre: nombre,
                    correo: correo,
                    distrito: distrito
                )
                vm.actualizarUsuario(actualizado)
                dismiss()
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.green)
            .foregroundColor(.white)
            .cornerRadius(10)
            
            Spacer()
        }
        .padding()
        .navigationTitle("Editar Usuario")
    }
}
```

---

## 4. Networking en iOS (Semana 14: `URLSession` + `Codable` + `AsyncImage`)

En exámenes finales de 1ACC0238 es muy común combinar **consumo de API REST (`URLSession` + `Codable`)** con **persistencia local (`SQLite3`)** (por ejemplo, listar productos/personajes desde una API y guardar favoritos en SQLite).

### 4.1 Modelo `Codable` + `Identifiable`
```swift
struct Producto: Identifiable, Codable {
    let id: Int
    let title: String
    let price: Double
    let image: String
}
```

### 4.2 Servicio con `URLSession` + `async/await`
```swift
class ApiService {
    func fetchProductos() async throws -> [Producto] {
        guard let url = URL(string: "https://fakestoreapi.com/products") else {
            throw URLError(.badURL)
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        
        return try JSONDecoder().decode([Producto].self, from: data)
    }
}
```

### 4.3 ViewModel con `@MainActor` y `Task`
```swift
@MainActor
class ProductoViewModel: ObservableObject {
    @Published var productos: [Producto] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let api = ApiService()
    
    func cargarProductos() async {
        isLoading = true
        do {
            productos = try await api.fetchProductos()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
```
> En la vista SwiftUI, se invoca con `.task { await vm.cargarProductos() }`.

### 4.4 `AsyncImage` (con los 3 estados exigidos en la diapositiva)
```swift
AsyncImage(url: URL(string: producto.image)) { phase in
    switch phase {
    case .empty:
        ProgressView()
    case .success(let image):
        image
            .resizable()
            .scaledToFit()
            .frame(width: 60, height: 60)
    case .failure:
        Image(systemName: "photo")
            .foregroundColor(.gray)
    @unknown default:
        EmptyView()
    }
}
```

---

## 5. Teoría Fija de Examen (Repaso Rápido)

### 5.1 Comparación de Persistencia en iOS (Semana 14)

| Tecnología | Mejor para | Complejidad | Seguridad |
| :--- | :--- | :---: | :---: |
| **UserDefaults** | Preferencias, tema oscuro, idioma (clave-valor pequeño). **Nunca** contraseñas. | Baja | Baja |
| **FileManager** | Archivos, PDFs, imágenes, multimedia (`Documents`, `Caches`, `Temporary`). | Baja | Media |
| **Keychain** | Contraseñas, tokens JWT, PIN, certificados (cifrado por hardware + Face ID/Touch ID). | Media | **Alta** |
| **Core Data** | Object Graph Management Framework para datos estructurados complejos. | Alta | Media |
| **SQLite** | Motor relacional ligero en un solo archivo `.sqlite`, control total con SQL, ACID. | Alta | Media |
| **SwiftData** | Framework moderno (iOS 17+) para SwiftUI usando macros, sobre Core Data. | Media | Media |

### 5.2 Property Wrappers en SwiftUI (No confundir)

| Wrapper | Dónde se usa | Propósito |
| :--- | :--- | :--- |
| `@State` | Vista (`struct`) | Estado local simple (`String`, `Int`, `Bool`) propio de esa vista. Se pasa con `$variable` para binding (`TextField`). |
| `@StateObject` | Vista padre (creadora) | **Crea y es dueña** de la instancia del `ObservableObject` (ViewModel). Sobrevive a redibujados. |
| `@ObservedObject` | Vista hija (receptora) | **Recibe** un `ObservableObject` creado en otra vista (ej. `ListUsers(vm: vm)`). |
| `@Published` | Dentro del `ViewModel` | Notifica automáticamente a las vistas suscritas cada vez que cambia su valor. |

---

## 6. Checklist Anti-Errores en el Examen (Xcode)

1. **Espacios alrededor del `=`**: en Swift `var vm=UsuarioViewModel()` da error si es inconsistente; siempre usa `var vm = UsuarioViewModel()`.
2. **Índices SQLite**:
   - `sqlite3_bind_*` empieza en **`1`** (`1, 2, 3...`).
   - `sqlite3_column_*` empieza en **`0`** (`0, 1, 2...`).
3. **`sqlite3_bind_text` con `SQLITE_TRANSIENT`**: evita texto basura/corrupto si Swift libera el string temporal antes de `sqlite3_step`.
4. **Olvidar `.onAppear { vm.cargarUsuarios() }`**: la lista saldrá vacía la primera vez que entres a `ListUsers`.
5. **Olvidar `sqlite3_finalize(statement)`**: puede bloquear la BD en operaciones siguientes.
6. **Crear proyecto con CoreData por error**: si al crear el proyecto en Xcode se marca CoreData, limpia las referencias de `managedObjectContext` en `ContentView` y `#Preview`.
