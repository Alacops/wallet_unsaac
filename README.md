# Wallet UNSAAC

Aplicativo de finanzas personales para Android del curso *Desarrollo de Software II
(IF616BIN)* — Escuela Profesional de Ingeniería Informática y de Sistemas, UNSAAC.

- **Sesión 1:** arquitectura por capas, tema Material 3 claro/oscuro, conexión
  preparada para Firebase y los cuatro retos de esa guía.
- **Sesión 2 (entregable D1):** primer **flujo BLoC completo** para los movimientos
  (carga, alta, edición, baja y limpieza) con pruebas unitarias, más los **cuatro
  retos** de la guía (edición, guardado visible, error con reintento y filtro).
- **Sesión 3 (avance de D2):** **autenticación con Firebase** (Email/Password),
  registro, inicio y **cierre de sesión**, sesión **persistente** gobernada por un
  `AuthBloc`; todo probado sin depender de Firebase (repositorio falso + modo local).
- **Sesión 4 (cierre de D2):** **navegación protegida con GoRouter**. Rutas
  declarativas (splash, login, registro, billetera, perfil y detalle con
  parámetro), un **guardián de sesión** en `redirect`, `refreshListenable`
  conectado al `AuthBloc`, un *shell* con **navegación inferior** y **página de
  error**, más **cinco pruebas de navegación**.
- **Sesión 5 (entregable D3):** persistencia en **Cloud Firestore** con una
  **colección por usuario** (`users/{uid}/transactions/{txId}`), un **mapper**
  dominio ↔ documento, **reglas de seguridad** con aislamiento por `uid` y
  validación de datos, un **índice compuesto** documentado y un **repositorio
  reactivo** (`watchSummary()` con `snapshots()`). Incluye los **tres retos**:
  consulta por rango (`watchMonth`), borrado lógico (`deletedAt`) y auditoría
  (`createdAt`/`updatedAt`/`createdBy` protegidos por reglas).
- **Sesión 6 (cierre de D3):** **CRUD reactivo y estados de interfaz**. El
  `MovementsBloc` pasa a **leer con el stream** (`watchSummary()` + `emit.forEach`),
  un **formulario modal** (`MovementFormSheet`) da de alta y edita con validación,
  la baja es **con confirmación**, la lista usa `ListView.builder` con `ValueKey` y
  se completan los **cuatro estados** (carga, vacío, datos y error). Incluye los
  **tres retos**: **edición optimista con rollback**, **búsqueda por texto** y
  **papelera con restauración**.

- **Sesión 10 (cierre de D4 · entregable E4):** **publicación en Google Play**.
  Versionado `10.0.0+10`, **keystore** de release y **firma condicional** en Gradle
  (credenciales fuera de git), **App Bundle firmado y ofuscado** (`app-release.aab`,
  *jar verified*) verificado con `bundletool`, documentación de publicación y de la
  ficha de Play. **Detalle novedoso:** tarjeta de **salud financiera** (tasa de
  ahorro con niveles y consejos, anillo animado). Incluye los **tres retos**:
  publicación controlada (documentada), **integración continua** (GitHub Actions
  con firma por secretos) y **flavors de entorno** (`--dart-define` + receta Gradle).

- **Autor:** 021501@unsaac.edu.pe
- **Docente:** Mtro. Ing. Yover Collantes Valer
- **Semestre:** 2026-II

## Estado verificado

```
flutter analyze   →  No issues found!
flutter test      →  +149: All tests passed!
flutter test --coverage        →  75.52 % de líneas (2061/2729)
integration_test (en emulador) →  1 prueba del flujo crítico en verde
flutter build appbundle --release --obfuscate  →  app-release.aab firmado (jar verified)
```

## Entorno

| Herramienta | Versión usada |
|-------------|---------------|
| Flutter     | 3.47.5 (stable) |
| Dart        | 3.13.4 |
| Git         | 2.54.0 |

Dependencias del flujo: `flutter_bloc`, `equatable`, `firebase_core`, `firebase_auth`,
`cloud_firestore` (persistencia reactiva), `go_router` (navegación declarativa) y
`bloc_test` (esta última en `dev_dependencies`).

## Puesta en marcha

```bash
flutter pub get      # instalar dependencias
flutter analyze      # análisis estático (debe salir "No issues found!")
flutter test         # 149 pruebas (dominio, blocs, Cubits, widgets, navegación, Firestore, CRUD, APIs, panel y salud financiera)
flutter run          # ejecutar en emulador o dispositivo Android
```

> En Windows, `flutter run` requiere habilitar el **Modo de desarrollador**
> (`start ms-settings:developers`) porque los plugins de Firebase usan symlinks.
> `flutter analyze` y `flutter test` funcionan sin él.

## Configurar Firebase

La app arranca en **modo local** con datos de demostración mientras
`lib/firebase_options.dart` conserve los marcadores `REEMPLAZAR`. La conexión no
bloquea el arranque: si falla o no está configurada, la tarjeta inferior muestra el
estado y la app sigue funcionando. Para conectar un proyecto real:

```bash
firebase login
dart pub global activate flutterfire_cli
flutterfire configure   # selecciona el proyecto y la plataforma android
flutter run
```

La tarjeta inferior de la app mostrará entonces **Firebase: conectado**.
`firebase_options.dart` se conserva como plantilla pública, **sin credenciales
reales**; `google-services.json` y los archivos de firma no se versionan
(ver `.gitignore`).

## Estructura y regla de dependencia

La dependencia apunta siempre **hacia el dominio**: la presentación conoce el
contrato `WalletRepository`, nunca la implementación concreta. El dominio no importa
Flutter ni Firebase.

```
lib/
├── app.dart                     # RepositoryProvider + BlocProvider + MaterialApp.router
├── main.dart                    # binding → preferencias → Firebase → runApp
├── firebase_options.dart        # plantilla (la reemplaza flutterfire configure)
├── core/
│   ├── config/                  # FirebaseStatus, FirebaseBootstrap
│   ├── router/                  # AppRoutes, AppRouter (redirect), GoRouterRefreshStream
│   ├── theme/                   # ThemeState, ThemeCubit, ThemePreferences, AppTheme
│   └── utils/                   # MoneyFormat, formatShortDate
├── features/auth/              # Sesión 3 — autenticación
│   ├── domain/
│   │   ├── entities/           # AuthUser (Equatable)
│   │   ├── failures/           # AuthFailureReason, AuthException, AuthMessages
│   │   └── repositories/       # AuthRepository (contrato de 5 operaciones)
│   ├── data/
│   │   ├── mappers/            # firebase_auth_error_mapper
│   │   └── repositories/       # FirebaseAuthRepository, InMemoryAuthRepository
│   └── presentation/
│       ├── blocs/auth/         # AuthBloc, AuthEvent, AuthState
│       ├── pages/              # LoginPage, RegisterPage
│       ├── utils/              # AuthValidators
│       └── widgets/            # AuthScaffold, AuthFormField
├── features/navigation/        # Sesión 4 — navegación protegida
│   └── presentation/
│       ├── pages/              # SplashPage, ProfilePage, RouteErrorPage
│       └── widgets/            # ShellScaffold (NavigationBar: Billetera · Panel · Perfil)
└── features/wallet/
    ├── domain/
    │   ├── entities/            # Movement (+ deletedAt/auditoría), WalletSummary
    │   └── repositories/        # WalletRepository (contrato reactivo: load/watch/CRUD)
    ├── data/
    │   ├── mappers/             # MovementFirestoreMapper (Movement ↔ documento)  ← S5
    │   └── repositories/        # InMemoryWalletRepository, FirestoreWalletRepository  ← S5
    └── presentation/
        ├── blocs/movements/     # MovementsBloc (reactivo), MovementsEvent, MovementsState, MovementFilter
        ├── cubits/              # PrivacyCubit (saldo privado)
        ├── pages/               # WalletHomePage, MovementDetailPage (/movement/:id), TrashPage (/trash)  ← S6
        └── widgets/             # BalanceCard, MovementTile, MovementFormSheet (alta/edición)  ← S6,
                                 #   FirebaseStatusCard, SeedColorSelector
```

## Flujo BLoC de movimientos

**Eventos** (`movements_event.dart`, jerarquía sellada):

| Evento | Intención |
|--------|-----------|
| `MovementsStarted` | suscribirse a `watchSummary()` (lectura reactiva, S6) |
| `MovementAdded(movement)` | registrar un movimiento nuevo |
| `MovementUpdated(movement)` | editar un movimiento (optimista, Reto 1) |
| `MovementRemoved(movementId)` | eliminar un movimiento por id (idempotente) |
| `MovementTrashed(movementId)` | enviar a la papelera (borrado lógico, Reto 3) |
| `MovementRestored(movementId)` | restaurar desde la papelera (Reto 3) |
| `MovementsFilterChanged(filter)` | filtrar la lista por tipo (solo vista) |
| `MovementsSearchChanged(query)` | buscar por título o categoría (solo vista, Reto 2) |
| `MovementsCleared` | vaciar el historial |

**Estados** (`movements_state.dart`, jerarquía sellada y exclusiva):

| Estado | Significado |
|--------|-------------|
| `MovementsInitial` | antes de la primera carga |
| `MovementsLoading` | hay una lectura en curso |
| `MovementsReady(summary)` | el resumen está listo para pintarse |
| `MovementsFailure(message)` | la última operación falló; mensaje apto para el usuario |

```
[Usuario pulsa "Ingreso"]
          │
context.read<MovementsBloc>().add(MovementAdded(movement))
          │
MovementsBloc._onAdded  →  repository.addMovement(...)
          │
emit(MovementsReady(summary))   // o MovementsFailure(mensaje) si falla
          │
BlocBuilder<MovementsBloc, MovementsState> + switch exhaustivo
          │
Lista y saldo reconstruidos
```

### Decisiones de diseño

1. **El estado inicial es `MovementsInitial`, no `MovementsLoading`.** La carga aún no
   comenzó; el evento `MovementsStarted` la inicia (`lazy: false` en `app.dart`).
2. **Solo la carga inicial emite `MovementsLoading`.** En alta y baja la lista ya está
   visible y no conviene reemplazarla por un indicador de pantalla completa.
3. **Cada operación del repositorio devuelve el resumen actualizado**, no `void`. Así
   el bloc no vuelve a leer tras cada cambio y queda libre de cálculos.
4. **`Movement` y `WalletSummary` implementan `Equatable`.** Sin igualdad por valor el
   bloc emitiría estados redundantes; con ella, eliminar un id inexistente no emite.
5. **Las acciones de la interfaz envían eventos, no llaman al repositorio.** La pantalla
   no contiene lógica de negocio.
6. **`emit.isDone` se comprueba tras cada `await`:** si el bloc se cerró durante la
   operación, emitir lanzaría `StateError`.

## Los cuatro retos (Sesión 2)

Integrados en el mismo flujo (alimentan los criterios «Flujo BLoC» y «Pruebas»):

| Reto | Nivel | Qué agrega |
|------|-------|-----------|
| 1 · Edición | Básico | `Movement.copyWith` (id inmutable), evento `MovementUpdated`, `updateMovement` en el repositorio (conserva la posición) y formulario mínimo |
| 2 · Guardado visible | Intermedio | `isSaving` en `MovementsReady`; el alta marca el guardado sin ocultar la lista |
| 3 · Error y reintento | Intermedio | `errorMessage` transitorio + `BlocListener`/`SnackBar`; el fallo de alta/baja conserva la lista |
| 4 · Filtro por tipo | Avanzado | `MovementFilter` + `visibleMovements`, `SegmentedButton` y `BlocSelector` (no reconstruye la tarjeta de saldo) |

> Los retos se trabajaron de forma acumulativa sobre `sesion-02` (comparten el
> mismo `MovementsReady`), con un commit descriptivo por reto.

## Autenticación con Firebase (Sesión 3 · avance de D2)

### Habilitar el proveedor

1. [Firebase Console](https://console.firebase.google.com/) → proyecto
   `wallet-unsaac-alain` (project_number `664747208936`).
2. **Authentication → Sign-in method → Email/Password → Habilitar**. Este flujo no
   requiere SHA-1 ni verificación por correo.
3. Verifica que la app Android está registrada con el `applicationId`
   `pe.edu.unsaac.wallet_unsaac` (el mismo de `google-services.json`).

Si el proveedor no está habilitado, el registro falla con `operation-not-allowed` y
la app muestra «El acceso con correo y contraseña no está habilitado en Firebase.».

### Modo local (sin Firebase)

Cuando Firebase no está listo, la app usa `InMemoryAuthRepository`: una cuenta de
demostración `estudiante@unsaac.edu.pe` / `wallet123`. **No es autenticación real**;
las contraseñas viven en memoria solo para la demo del taller.

### Flujo del `AuthBloc`

**Eventos** (`auth_event.dart`): `AuthStarted` (observar la sesión),
`AuthLoginRequested`, `AuthRegisterRequested`, `AuthLogoutRequested`.

**Estados** (`auth_state.dart`): `AuthInitial`, `AuthLoading`,
`AuthAuthenticated(user, {message})`, `AuthUnauthenticated({message})`.

El `AuthBloc` escucha el stream `authStateChanges()` con `emit.forEach`, de modo que
la **sesión persiste** entre reinicios: Firebase la restaura y el estado decide entre
la pantalla de acceso y la billetera. Desde la Sesión 4 esa decisión la ejecuta el
**guardián `redirect` de GoRouter** (ver más abajo), no una pantalla intermedia.
`AuthLoading` no desmonta el formulario: el `redirect` conserva la ruta actual.

### Errores de Firebase → mensajes estables

`firebase_auth_error_mapper.dart` traduce el `code` del SDK (sin prefijo `auth/`) a un
`AuthFailureReason` y a un texto de `AuthMessages`:

| Código de Firebase | Mensaje para el usuario |
|--------------------|-------------------------|
| `invalid-email` | El correo no tiene un formato válido. |
| `user-not-found`, `wrong-password`, `invalid-credential` | Correo o contraseña incorrectos. |
| `email-already-in-use` | Ya existe una cuenta con este correo. |
| `weak-password` | La contraseña es demasiado débil. Usa al menos 6 caracteres. |
| `operation-not-allowed` | El acceso con correo y contraseña no está habilitado en Firebase. |
| `too-many-requests` | Demasiados intentos. Espera unos minutos y vuelve a intentarlo. |
| `network-request-failed` | No se pudo conectar. Revisa tu conexión a Internet. |
| (desconocido) | Ocurrió un error inesperado. Inténtalo de nuevo. |

`user-not-found` y `wrong-password` comparten el mismo mensaje a propósito: no se
enumeran cuentas (recomendación de OWASP).

### Verificación de D2 parcial (Sesión 3)

- [x] Registro, acceso y cierre funcionan con Firebase real o modo local.
- [x] La sesión persiste al reiniciar la app.
- [x] El estado de `AuthBloc` decide login o billetera.
- [x] Los errores tienen mensajes comprensibles.
- [x] Existen pruebas del bloc y de widget.
- [x] `flutter analyze` y `flutter test` en verde.
- [x] Sin contraseñas, tokens ni credenciales en el repositorio.

### Retos de ampliación (Sesión 3)

| Reto | Nivel | Qué agrega |
|------|-------|-----------|
| 1 · Recuperación de contraseña | Básico | `sendPasswordResetEmail` en el contrato y las dos implementaciones; evento `AuthPasswordResetRequested`; enlace «¿Olvidaste tu contraseña?». El mensaje es **genérico** (no revela si el correo existe) |
| 2 · Perfil con nombre | Intermedio | `updateDisplayName` (el `uid` no cambia); evento `AuthDisplayNameUpdated`; botón de perfil con la inicial y un formulario para editar el nombre. Un nombre vacío se ignora |
| 3 · Sesión expirada | Avanzado | `AuthMessages.sessionExpired`; `_stateForUser` distingue un **cierre voluntario** (pasa por `AuthLoading`) de una **expiración** (el stream emite `null` sobre una sesión activa); `SnackBar` con «Volver a iniciar sesión» |

**¿Por qué no se guarda el token en la app?** Firebase Authentication conserva y
restaura la sesión de forma segura en el dispositivo; duplicar el token en la app
sería una segunda fuente de verdad que puede quedar desincronizada y amplía la
superficie de ataque. La app solo observa `authStateChanges()`.

## Navegación protegida con GoRouter (Sesión 4 · cierre de D2)

La Sesión 4 reemplaza la navegación imperativa por una **navegación declarativa**
con `go_router`. El enrutador (`core/router/app_router.dart`) se crea una vez en un
`State` —no en `build`, para no perder la pila al cambiar el tema— y se monta en
`MaterialApp.router`.

### Tabla de rutas

| Ruta | Nombre | Pantalla | Acceso |
|------|--------|----------|--------|
| `/splash` | `splash` | `SplashPage` | pública (transitoria) |
| `/login` | `login` | `LoginPage` | pública |
| `/register` | `register` | `RegisterPage` | pública |
| `/home` | `home` | `WalletHomePage` (rama del *shell*) | privada |
| `/profile` | `profile` | `ProfilePage` (rama del *shell*) | privada |
| `/movement/:id` | `movementDetail` | `MovementDetailPage` | privada · parámetro de ruta |

Las rutas se centralizan en `AppRoutes` (sin cadenas mágicas en las pantallas). El
nombre se usa con `goNamed`/`pushNamed`; `/movement/:id` recibe el `id` por
`state.pathParameters['id']`.

### Guardián de sesión (`redirect`)

El `redirect` es la **única autoridad de acceso**. Se reevalúa en cada emisión del
`AuthBloc` gracias a `GoRouterRefreshStream` (un `Listenable` que envuelve
`authBloc.stream`):

| Estado de `AuthBloc` | Decisión |
|----------------------|----------|
| `AuthInitial` | va a `/splash` |
| `AuthLoading` | conserva la ruta actual (el botón del formulario muestra la carga) |
| `AuthAuthenticated` | si está en `/splash`, `/login` o `/register` → `/home`; si no, se queda |
| `AuthUnauthenticated` | si intenta una ruta privada → `/login`; si no, se queda |

No se redirige a la misma ruta ni se crean bucles: cada estado tiene una salida.

### Matriz de accesos

| Estado | `/login` | `/register` | `/home` | `/profile` | `/movement/tx-001` | Ruta inválida |
|--------|----------|-------------|---------|------------|--------------------|---------------|
| Sin sesión | Permitido | Permitido | → login | → login | → login | Error |
| Con sesión | → home | → home | Permitido | Permitido | Permitido | Error |
| Sesión expirada | → login | → login | → login | → login | → login | Error |

### `go` vs `push` vs `pop`

- **`go`** reemplaza la ubicación (cambia de sección). El guardián y el *shell* usan
  `go`/`goBranch`.
- **`push`** apila una pantalla encima (login → registro; billetera → detalle), de
  modo que el botón atrás la cierra.
- **`pop`** vuelve a la pantalla anterior de la pila (registro y detalle).

El registro no se cierra a mano al autenticarse: la redirección de sesión lo
reemplaza. El *shell* usa `StatefulNavigationShell`, que **conserva el estado de
cada pestaña** (billetera y perfil) al cambiar de rama.

### Página de error

`errorBuilder` muestra `RouteErrorPage` cuando ninguna ruta coincide. Explica el
problema y ofrece volver al inicio o al acceso; no muestra trazas internas.

### Cinco pruebas de navegación (`test/navigation_test.dart`)

Montan la app real con `FakeAuthRepository` y navegan por URL con
`GoRouter.of(context)`:

1. sin sesión, una ruta privada (`/home`) redirige al login;
2. con sesión, `/login` redirige a la billetera;
3. el cierre de sesión desde el perfil vuelve al login;
4. el detalle recibe el identificador por parámetro de ruta (`/movement/tx-001`);
5. una ruta inexistente muestra la página de error.

### Verificación de D2 (cierre)

- [x] `go_router` declarado en `pubspec.yaml` y rutas nombradas en `AppRoutes`.
- [x] Rutas protegidas con `redirect` (matriz de accesos).
- [x] `refreshListenable` conectado al `AuthBloc`.
- [x] `MaterialApp.router` estable (enrutador creado en un `State`).
- [x] *Shell* con navegación inferior y dos ramas con estado.
- [x] Detalle con parámetro y página de error.
- [x] Cinco pruebas de navegación; suite completa (71) y `flutter analyze` en verde.

## Cloud Firestore (Sesión 5 · cierre de D3)

La Sesión 5 sustituye el almacenamiento en memoria por **Cloud Firestore** sin tocar
la presentación: ambos repositorios cumplen el contrato `WalletRepository`. `app.dart`
elige `FirestoreWalletRepository` si Firebase está listo y `InMemoryWalletRepository`
en modo local.

### Modelo: una colección por usuario

```
users/{uid}/transactions/{txId}
```

La identidad del usuario es la raíz; los movimientos viven en una **subcolección**.
Se prefiere a una colección global filtrada por `uid` por tres razones: **aislamiento**
(la regla se escribe una vez sobre la ruta), **consultas** (no hace falta filtrar por
`uid` en cada lectura) y **reglas** (la propiedad se expresa en el camino).

| Campo | Tipo | Restricción |
|-------|------|-------------|
| `title` | string | 1 a 120 |
| `category` | string | hasta 60 |
| `amount` | number | > 0 y ≤ 1 000 000 |
| `type` | string | `income` o `expense` |
| `date` | timestamp | fecha del movimiento |
| `deletedAt` | timestamp \| null | borrado lógico (Reto 2) |
| `createdAt` / `updatedAt` | timestamp | auditoría del servidor (Reto 3) |
| `createdBy` | string | `uid` del autor (Reto 3) |

El `id` **no se guarda**: es el identificador del documento. El mapper
(`MovementFirestoreMapper`) convierte `DateTime` ↔ `Timestamp`, tolera campos
faltantes y es lo único que importa `cloud_firestore` en la lectura/escritura.

### Reglas de seguridad (`firestore.rules`)

- exigen `request.auth != null` (`signedIn`);
- comparan `request.auth.uid` con el `uid` de la ruta (`owns`) → **aislamiento**;
- validan que solo existan los campos permitidos, con tipos, longitudes, monto y fecha;
- **Reto 3:** `createdBy == request.auth.uid` al crear y `createdAt`/`createdBy`
  **inmutables** al editar, de modo que el cliente no puede falsificar la autoría.

Publicación: `firebase deploy --only firestore:rules`. El modo de prueba se cierra
antes de entregar.

### Matriz de acceso (probada con dos usuarios)

| Caso | Usuario A | Usuario B |
|------|-----------|-----------|
| Lee su colección | Permitido | Permitido |
| Lee la colección ajena | Denegado | Denegado |
| Crea datos inválidos | Denegado | Denegado |
| Elimina su movimiento | Permitido | Permitido |

El caso permitido y el denegado se evidencian en el **simulador de reglas** de la
consola de Firebase (`permission-denied`): es la evidencia central de D3.

### Repositorio reactivo e índices

`watchSummary()` devuelve `Stream<WalletSummary>` apoyado en `snapshots()`, ordenado
por `date` descendente; `loadSummary()` sigue existiendo para una lectura puntual (la
usa, por ejemplo, la papelera con `loadTrash()`). Desde la **Sesión 6** el
`MovementsBloc` consume el stream con `emit.forEach` (ver más abajo). El **índice
compuesto** de ejemplo
(`type` ASC + `date` DESC) se declara en `firestore.indexes.json`; `watchMonth` usa un
rango sobre `date` que resuelve el índice de un solo campo. La **caché** de Firestore
acelera la lectura sin conexión, pero **no reemplaza a las reglas**: estas se evalúan
en el servidor.

### Los tres retos (Sesión 5)

- **Reto 1 · Consulta por rango:** `watchMonth(DateTime month)` filtra con
  `date >= inicio` y `date < fin`, ordena descendente y no trae documentos de otro mes.
- **Reto 2 · Borrado lógico:** `softDelete(movementId)` marca `deletedAt`; el movimiento
  desaparece de la lista pero el documento se conserva y el `id` no se pierde.
- **Reto 3 · Auditoría de escrituras:** el servidor fija `createdAt`/`updatedAt` con
  `serverTimestamp()` y `createdBy` con el `uid`; las reglas impiden cambiar la autoría.

### Verificación de D3 (cierre)

- [x] Colección por usuario operativa (`users/{uid}/transactions`).
- [x] Reglas publicadas con aislamiento por `uid` y validación de datos.
- [x] Mapper `fromMap`/`toMap` documentado y probado.
- [x] Repositorio reactivo con `snapshots()` (`watchSummary`).
- [x] Índice compuesto declarado en `firestore.indexes.json`.
- [x] Caché sin conexión explicada (no sustituye a las reglas).
- [x] Aislamiento probado con dos usuarios (simulador).
- [x] Ocho pruebas nuevas; suite completa (79) y `flutter analyze` en verde.

## CRUD reactivo y estados de interfaz (Sesión 6 · cierre de D3)

La Sesión 6 completa el ciclo **alta → lectura → edición → baja** sobre la lectura
reactiva de la Sesión 5. El cambio de fondo es que el `MovementsBloc` deja de leer
de forma puntual y pasa a **suscribirse al stream**:

```dart
// MovementsStarted
emit(const MovementsLoading());
await emit.forEach<WalletSummary>(
  repository.watchSummary(),
  onData: (summary) => MovementsReady(summary, filter: ..., query: ...),
  onError: (_, _) => const MovementsFailure(loadFailureMessage),
);
```

El **stream es la fuente de verdad**: cuando Firestore (o el repositorio en memoria)
confirma un cambio, la lista se actualiza sola. Las escrituras solo envían la
intención; el resumen vuelve por el stream.

### Formulario, lista y confirmación

- **`MovementFormSheet`** es una hoja modal (`showModalBottomSheet` con
  `isScrollControlled`) que sirve para **alta y edición**. Valida título (1–120),
  categoría y monto (> 0); al guardar **devuelve un `Movement`** y la pantalla decide
  si envía `MovementAdded` o `MovementUpdated`. No conoce el bloc.
- **Baja con confirmación:** el botón de cada fila abre un `AlertDialog`; solo al
  confirmar se envía el evento. La baja es a la **papelera** (borrado lógico), así que
  el diálogo aclara que se puede restaurar.
- **Lista eficiente:** `ListView.builder` con una `ValueKey('movement_<id>')` por fila,
  de modo que Flutter conserva el estado correcto al editar o reordenar.
- **Cuatro estados distinguibles:** carga (`CircularProgressIndicator`), **vacío**
  (tarjeta con acción «Nuevo»), **datos** (lista + saldo) y **error** (`_ErrorView`
  con reintento). El fallo de una escritura no reemplaza la lista: muestra un `SnackBar`.

### Los tres retos (Sesión 6)

| Reto | Nivel | Qué agrega |
|------|-------|-----------|
| 1 · Edición optimista | Intermedio | `_onUpdated` refleja el cambio en la lista **de inmediato**, envía la escritura y **revierte** al resumen anterior con un mensaje si el repositorio falla; prueba de rollback |
| 2 · Búsqueda y filtro | Intermedio | `query` en `MovementsReady` + evento `MovementsSearchChanged`; `visibleMovements` filtra por texto (título/categoría) **y** por tipo sin tocar el saldo; `TextField` de búsqueda sobre el `SegmentedButton` |
| 3 · Papelera y restauración | Avanzado | `restore` y `loadTrash` en el contrato y las dos implementaciones; `MovementTrashed`/`MovementRestored`; `TrashPage` (ruta `/trash`) lista los borrados y los restaura; el ciclo conserva el `id` |

### Verificación de D3 (cierre · Sesión 6)

- [x] CRUD por usuario completo (alta, edición, baja y restauración).
- [x] Lectura reactiva en el bloc (`watchSummary` + `emit.forEach`).
- [x] Formulario de alta/edición validado (hoja modal).
- [x] Baja con confirmación; papelera con restauración (Reto 3).
- [x] Lista con `ListView.builder` y `ValueKey`; saldo en el dominio.
- [x] Cuatro estados de interfaz (carga, vacío, datos y error).
- [x] Reglas verificadas con aislamiento por `uid` (simulador, S5).
- [x] Pruebas del bloc y del formulario; suite completa (87) y `flutter analyze` en verde.

## Sesión 7 — APIs REST y manejo de errores (D4)

La billetera consume dos servicios REST públicos, cada uno con su propio
contrato, independientes de Firestore. Si un servicio falla, el saldo y los
movimientos siguen funcionando.

### Fuentes y URLs

| Fuente | Origen / licencia | URL base | Clave |
|--------|-------------------|----------|-------|
| Clima de Cusco | [Open-Meteo](https://open-meteo.com/en/docs) · CC BY 4.0 | `https://api.open-meteo.com` → `/v1/forecast` | no requiere |
| Tipo de cambio (Reto 1) | [open.er-api.com](https://www.exchangerate-api.com/docs/free) · ExchangeRate-API (acceso abierto) | `https://open.er-api.com` → `/v6/latest/USD` | no requiere |

La URL base es configurable con `--dart-define`; **nunca** se escribe en el código.

### Capas

`WeatherCard` → `WeatherBloc` → `WeatherRepository` (contrato) →
`OpenMeteoWeatherRepository` (http + timeout + reintentos). El JSON se traduce en
`OpenMeteoMapper`; el dominio no conoce `http` ni `dart:convert`. El tipo de
cambio (Reto 1) sigue el mismo patrón en `features/exchange/`.

### Taxonomía de errores y mensajes

| Motivo | Origen | Mensaje al usuario | ¿Reintenta? |
|--------|--------|--------------------|-------------|
| `network` | `SocketException` / `ClientException` | «Sin conexión. Revisa tu red…» | sí |
| `timeout` | `.timeout()` superado | «El servicio tardó demasiado…» | sí |
| `server` | HTTP 5xx | «El servicio externo no está disponible…» | sí |
| `unauthorized` | HTTP 401 / 403 | «El servicio rechazó la credencial…» | no |
| `notFound` | HTTP 404 | «No se encontró el recurso…» | no |
| `invalidResponse` | JSON malformado o inesperado | «La respuesta… no tiene el formato esperado.» | no |
| `unknown` | otros | «Ocurrió un error inesperado.» | no |

**Política de reintento:** un reintento automático y acotado para fallos
transitorios (`network`, `timeout`, `server`); los demás no se reintentan.
Luego, el usuario decide con el botón «Reintentar».

### Configuración con `--dart-define`

```bash
# URL por defecto (producción)
flutter run --dart-define=OPEN_METEO_BASE_URL=https://api.open-meteo.com

# Host inválido para reproducir el error de red
flutter run --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example

# La clave nunca va en el código ni en el README (Reto 3)
flutter run --dart-define=OPEN_METEO_API_KEY=...
```

### Servidor apagado (evidencia D4)

Con una URL inválida (o sin red), la tarjeta de clima muestra el mensaje de
error y el botón «Reintentar»; **el saldo y los movimientos siguen operativos**,
porque Firestore y el servicio externo son fuentes independientes. Al restaurar
la URL correcta, «Reintentar» vuelve a consultar y la tarjeta muestra el clima.

### Retos de la Sesión 7

| Reto | Nivel | Cómo se resolvió |
|------|-------|------------------|
| 1 · Segunda fuente REST | Intermedio | `features/exchange/` consume open.er-api.com (USD→PEN) con su entidad, contrato, mapper, repositorio, bloc y tarjeta; mismo patrón de errores; no rompe el clima ni el CRUD |
| 2 · Caché de la última respuesta | Intermedio | `WeatherCache` (SharedPreferences) guarda cada éxito; ante un fallo el `WeatherBloc` muestra el último dato con la insignia **«Desactualizado»**; nunca se cachea la clave |
| 3 · Servicio autenticado | Avanzado | la clave se inyecta con `--dart-define` y se envía como `Authorization: Bearer` **solo si existe**; los códigos 401 y 403 se traducen a `unauthorized` con mensaje de credencial (prueba dedicada del 403) |

### Verificación de D4 (cierre · Sesión 7)

- [x] Servicio externo integrado (Open-Meteo) con `http` y `Uri`.
- [x] JSON transformado a dominio por el mapper; tipos y fecha validados.
- [x] Estados de carga, éxito y error en la tarjeta; reintento manual y automático.
- [x] Clave fuera del código, con `--dart-define`.
- [x] Servidor apagado documentado; la billetera no se bloquea.
- [x] Firestore y API externa desacoplados (fuentes independientes).
- [x] Pruebas con `MockClient`, de bloc y de tarjeta (clima y cambio).
- [x] Suite completa (109) y `flutter analyze` en verde.

## Panel, gráficas y filtros (Sesión 8 · cierre de D4 y sustentación E3)

El panel es una tercera pestaña del shell (**Billetera · Panel · Perfil**). No
crea una segunda fuente de datos: escucha el mismo `MovementsBloc` y transforma
el `WalletSummary` en indicadores y series con `DashboardCalculator`, en el
dominio y sin widgets. Así la misma lógica se prueba con pruebas unitarias en
milisegundos y las gráficas reciben datos ya agregados.

### Cálculo en el dominio

`features/dashboard/domain/entities/dashboard_data.dart` define las entidades y
el cálculo:

| Pieza | Rol |
|-------|-----|
| `CategoryTotal` | categoría, total y conteo (gráfico circular) |
| `MonthlyTotal` | año, mes, ingresos y egresos; `label` → `nov 26` (gráfico de barras) |
| `DashboardFilter` | tipo y rango de fechas; `copyWith` con `clearType`/`clearRange` para volver un campo a `null` |
| `DashboardData` | indicadores, series por categoría y mes, conteo, saldo acumulado (Reto 1) y variación de egresos (Reto 2) |
| `DashboardCalculator` | **filtra antes de agregar**: suma ingresos/egresos, agrupa por categoría (orden descendente) y por año-mes (orden cronológico) |

**Regla de oro:** el filtro se aplica antes de sumar, de modo que los
indicadores y las gráficas son siempre coherentes; nunca se totaliza algo que la
gráfica luego oculte.

### Gráficas con `fl_chart`

Una sola dependencia de visualización (`fl_chart: ^1.3.0`):

- **Circular** por categoría: sectores ordenados de mayor a menor, porcentaje
  dentro del sector si pesa al menos 8 %, leyenda con nombre y monto, y estado
  vacío si no hay datos.
- **Barras** por mes: dos barras (ingresos/egresos), eje Y desde cero con margen
  del 25 %, etiquetas de mes abreviadas y grilla horizontal suave.

### Rendimiento

El panel recalcula solo cuando cambian el `WalletSummary` o el filtro; los
widgets hijos reciben datos ya agregados y no crean controladores ni listas
costosas dentro de `build`. Si el cálculo creciera, se mide con
`flutter run --profile` antes de optimizar (medir antes de optimizar).

### Retos de la Sesión 8

| Reto | Nivel | Cómo se resolvió |
|------|-------|------------------|
| 1 · Saldo acumulado | Intermedio | `DashboardCalculator` arma `balanceSeries` (saldo acumulado por día, en orden cronológico) y un `LineChart` la pinta con estado vacío si hay menos de dos días; prueba de la serie con datos conocidos |
| 2 · Comparación con el mes anterior | Intermedio | se calcula la variación porcentual de egresos del último mes frente al anterior; se muestra flecha y porcentaje; **división por cero** → `null` (sin mes comparable); prueba del cálculo |
| 3 · Exportar a CSV | Avanzado | `DashboardCsv` genera categoría, total y conteo (RFC 4180, entrecomillado); el botón copia al portapapeles; **nunca** exporta títulos, `uid` ni auditoría; prueba del formato |

### Verificación de D4 (cierre) y E3

- [x] `fl_chart` en `pubspec.yaml`; una sola librería de gráficas.
- [x] `DashboardCalculator` en el dominio, probado sin widgets.
- [x] Gráfico circular por categoría y de barras por mes.
- [x] Filtros por tipo y rango de fechas (el filtro antecede a la agregación).
- [x] Estados de carga, error y vacío en el panel y en cada gráfica.
- [x] Pestaña Panel en el shell, conservando el estado de las tres ramas.
- [x] Pruebas de cálculo y de widget; `flutter analyze` y la suite en verde.

## Pruebas, rendimiento y seguridad (Sesión 9 · cierre de D4 y avance D5)

La Sesión 9 cierra la pirámide de pruebas, mide el rendimiento y revisa la
seguridad antes del release.

### Pirámide de pruebas

- **Unitarias/widget con `mocktail`**: `mocktail` declara la respuesta de la
  dependencia y verifica las llamadas sin generar código. `test/features/auth/
  mocktail_auth_bloc_test.dart` (login, credenciales inválidas, sesión restaurada
  por el stream, cierre) y `test/features/weather/mocktail_weather_bloc_test.dart`
  (éxito y `timeout`). Ninguna depende de Firebase ni de Internet.
- **Casos límite**: `dashboard_edge_test.dart` (filtro sin coincidencias → panel
  vacío; más egresos que ingresos → saldo negativo) y
  `weather_failure_messages_test.dart` (todo motivo tiene mensaje; el de red
  conserva el suyo).
- **Integración** (`integration_test/app_test.dart`): recorre la app real en el
  emulador — acceso → billetera → panel con sus dos gráficas. Reserva el
  dispositivo para el camino crítico.

```bash
flutter test                                  # 136 unitarias/widget
flutter test integration_test/app_test.dart -d <emulador>   # 1 de integración
```

### Cobertura

```bash
flutter test --coverage        # genera coverage/lcov.info
```

**75.52 %** de líneas (2061/2729). El detalle y las exclusiones justificadas
(E/S de Firebase, widgets de diseño) están en [`docs/cobertura.md`](docs/cobertura.md).

### Rendimiento

Se perfila en `flutter run --profile` sobre el panel (tres gráficas de
`fl_chart`). El micro-benchmark `benchmark/dashboard_benchmark.dart` mide
`DashboardCalculator.build`: 2.2 ms con 100 movimientos, 21 ms con 1 000 y 210 ms
con 10 000. A tamaños reales el cálculo es sub-frame, así que **no** se usa
`compute`; sí se envolvieron las gráficas en `RepaintBoundary` para aislar su
repintado. Decisión y método en [`docs/informe_rendimiento.md`](docs/informe_rendimiento.md).

```bash
dart run benchmark/dashboard_benchmark.dart
```

### Seguridad

- **Reglas de Firestore probadas sin tocar producción** (Reto 1): `test/rules/`
  usa `@firebase/rules-unit-testing` sobre el emulador (lectura propia, lectura
  ajena, sesión anónima, alta válida, monto no positivo, tipo fuera de catálogo y
  autor falsificado): 7 pruebas en verde.

  ```bash
  cd test/rules && npm install
  firebase emulators:exec --only firestore --project demo-wallet "npm test"
  ```

- **Escaneo de secretos** (Reto 3): `gitleaks` sobre los 42 commits. El único
  hallazgo —la API key pública de cliente Firebase en `firebase_options.dart`— se
  analizó (no es un secreto: la seguridad la imponen las reglas) y se registró en
  `.gitleaks.toml` con su justificación. Rescan: **no leaks found**.

  ```bash
  gitleaks git -c .gitleaks.toml .
  ```

- Checklist completo y hallazgos priorizados en [`docs/seguridad.md`](docs/seguridad.md).

### Retos de la Sesión 9

| Reto | Nivel | Cómo se resolvió |
|------|-------|------------------|
| 1 · Pruebas de reglas automatizadas | Avanzado | emulador de Firestore + `@firebase/rules-unit-testing` en `test/rules/`; 7 pruebas de lectura propia/ajena y validación de datos; la regla se prueba sin tocar producción |
| 2 · Benchmark del panel | Intermedio | `benchmark/dashboard_benchmark.dart` mide `DashboardCalculator.build` con 100/1 000/10 000 movimientos; la decisión sobre `compute` se basa en los números |
| 3 · Escaneo de secretos | Intermedio | `gitleaks` sobre el historial; hallazgo único analizado y resuelto con un allowlist justificado en `.gitleaks.toml`; rescan limpio |

### Verificación de D5

- [x] Diez pruebas nuevas (unitarias/widget) con `mocktail` y casos límite.
- [x] Una prueba de integración del flujo crítico (en emulador).
- [x] Reporte de cobertura generado y explicado.
- [x] Informe de rendimiento con medición y decisión (medir antes de optimizar).
- [x] Reglas y secretos revisados; reglas probadas sobre el emulador.
- [x] Ofuscación del release documentada.
- [x] `flutter analyze` y la suite en verde.

## Publicación en Google Play y cierre (Sesión 10 · E4)

La Sesión 10 cierra la Unidad Didáctica II con el **producto final publicable**:
un App Bundle firmado, verificado y listo para la pista de prueba interna de Play.

### Versionado y firma

- `pubspec.yaml` → `version: 10.0.0+10` (`versionName` 10.0.0, `versionCode` 10).
  Cada subida a Play necesita un `versionCode` mayor; no se reutiliza.
- Keystore de release en `android/keystore/wallet-unsaac.jks` y credenciales en
  `android/key.properties`, **ambos fuera de git** (`.gitignore`). La plantilla sin
  secretos es `android/key.properties.example`.
- `android/app/build.gradle.kts` firma el release con la clave si existe
  `key.properties`; si no, cae a debug para no bloquear el desarrollo. **Nunca** se
  publica un AAB firmado con debug.

### Compilar y verificar

```bash
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
#  → build/app/outputs/bundle/release/app-release.aab   (firmado, jar verified)
#  → build/symbols/                                      (símbolos de ofuscación)

java -jar bundletool.jar build-apks \
  --bundle=build/app/outputs/bundle/release/app-release.aab \
  --output=build/wallet.apks --mode=universal
java -jar bundletool.jar install-apks --apks=build/wallet.apks
```

La firma se comprobó con `jarsigner -verify` (**jar verified**, firmante
`CN=Alain Armando Condori Contreras`, coincide con el keystore). Los pasos de Play
Console (ficha, seguridad de datos, pista interna) son administrativos y se
documentan en [`docs/publicacion.md`](docs/publicacion.md) y
[`docs/checklist_publicacion.md`](docs/checklist_publicacion.md).

### Detalle novedoso: salud financiera

La pantalla principal muestra una tarjeta de **salud financiera** con la **tasa de
ahorro** del período (saldo ÷ ingresos) en un **anillo animado**, con nivel
(Excelente / Buena / Ajustada / En riesgo) y un consejo accionable. La métrica se
calcula en el dominio (`FinancialHealth.fromSummary`, pura y testeable); el anillo
va envuelto en `RepaintBoundary` (criterio de rendimiento de la Sesión 9) y respeta
la **privacidad** del saldo (si el saldo está oculto, el anillo también).

### Los tres retos (Sesión 10)

| Reto | Nivel | Cómo se resolvió |
|------|-------|------------------|
| 1 · Publicación pública controlada | Avanzado | procedimiento documentado en `docs/publicacion.md` (grupo cerrado, tiempos de revisión, sin datos reales); los pasos requieren cuenta de desarrollador |
| 2 · Integración continua | Intermedio | `.github/workflows/ci.yml`: `analyze`+`test` siempre; en la rama de release reconstruye el keystore desde **secretos** y compila el AAB firmado en entorno limpio, guardando AAB y símbolos como artefactos |
| 3 · Flavors de entorno | Intermedio | `lib/core/config/app_flavor.dart` lee `--dart-define=FLAVOR=dev\|prod` (cinta "DEV", título y `applicationId` distintos); la receta Gradle de `productFlavors` se documenta en `docs/manual_tecnico.md` |

### Documentación de E4

- Manual de usuario: [`docs/manual_usuario.md`](docs/manual_usuario.md)
- Manual técnico: [`docs/manual_tecnico.md`](docs/manual_tecnico.md)
- Guion del video: [`docs/guion_video.md`](docs/guion_video.md)
- Póster: [`docs/poster.md`](docs/poster.md)

### Verificación de E4

- [x] Producto final funcionando (flujo completo).
- [x] AAB firmado y ofuscado, verificado con `bundletool` y `jarsigner`.
- [x] Versionado incrementado; keystore y credenciales fuera de git.
- [x] CI que analiza, prueba y compila el AAB con secretos (Reto 2).
- [x] Flavors de entorno por `--dart-define` (Reto 3).
- [x] Manuales, guion de video y póster.
- [x] Detalle novedoso (salud financiera) con lógica en el dominio y pruebas.
- [x] `flutter analyze` y la suite (**149**) en verde.

## Pruebas

149 pruebas unitarias/widget en `test/` (más 1 de integración en `integration_test/`):

| Archivo | Qué verifica |
|---------|--------------|
| `movement_firestore_mapper_test.dart` | mapper de la Sesión 5: `toMap` convierte la fecha en `Timestamp` y omite los campos nulos, `fromMap` reconstruye el `id` y usa valores seguros, y conserva borrado lógico y auditoría |
| `in_memory_wallet_repository_test.dart` | repositorio reactivo: `watchSummary` emite el estado inicial y los cambios, `watchMonth` filtra por mes (Reto 1) y `softDelete` oculta sin borrar (Reto 2) |
| `navigation_test.dart` | navegación de la Sesión 4: guardián de sesión (ruta privada → login, login → billetera), cierre desde el perfil, detalle con parámetro de ruta y página de error |
| `movements_bloc_test.dart` | pruebas del bloc: estado inicial, alta, edición, baja, no-emisión, limpieza, guardado visible, filtro por tipo, caminos de error y, de la Sesión 6, **lectura reactiva**, **edición optimista con rollback** (Reto 1), **búsqueda** (Reto 2) y **papelera/restauración** (Reto 3) |
| `movement_form_test.dart` | Sesión 6: el estado vacío ofrece crear, el formulario modal da de alta y actualiza la lista, y no se cierra si falta el título (validación) |
| `movements_state_test.dart` | 5 pruebas de igualdad por valor de entidades y estados |
| `wallet_home_page_test.dart` | vistas de éxito, privacidad, error de carga y SnackBar de fallo de alta desde el formulario |
| `auth/auth_bloc_test.dart` | pruebas del `AuthBloc`: inicial, sesión persistida, acceso, error, registro, cierre (limpio y fallido) y los retos 1-3 (recuperación, perfil y expiración) |
| `auth/auth_widget_test.dart` | validación del formulario, acceso correcto abre la billetera, fallo muestra el mensaje, el registro exige confirmación y la sesión expirada vuelve al login |
| `auth/auth_validators_test.dart`, `auth/auth_error_mapper_test.dart` | validaciones de correo/contraseña y traducción de códigos de Firebase |
| `privacy_test.dart`, `seed_color_test.dart`, `theme_persistence_test.dart` | retos de la Sesión 1 (privacidad, color semilla, persistencia del tema) |
| `weather/weather_repository_test.dart` | Sesión 7: `MockClient` cubre 200 con JSON válido, 500 con reintento, 401 sin reintento, **403→credencial** (Reto 3), JSON inválido, timeout y falla de red |
| `weather/weather_bloc_test.dart` | `WeatherBloc`: carga→clima, error traducido sin caché y, del Reto 2, dato de caché marcado **desactualizado** y escritura en caché tras un éxito |
| `weather/weather_card_test.dart` | la tarjeta muestra el clima, reintenta volviendo a llamar al repositorio y pinta la insignia **«Desactualizado»** (Reto 2) |
| `exchange/exchange_repository_test.dart`, `exchange/exchange_bloc_test.dart`, `exchange/exchange_card_test.dart` | Reto 1 (segunda fuente REST): decodificación, 500 con reintento, JSON inválido, falla de red, bloc y tarjeta con reintento |
| `dashboard/dashboard_calculator_test.dart` | Sesión 8: `DashboardCalculator` agrega ingresos/egresos/saldo, agrupa por categoría (orden descendente) y por mes (cronológico), filtra por tipo y por rango, y produce un panel vacío |
| `dashboard/dashboard_retos_test.dart` | Sesión 8: saldo acumulado por día (Reto 1), variación de egresos frente al mes anterior y división por cero → `null` (Reto 2) y formato CSV con entrecomillado (Reto 3) |
| `dashboard/dashboard_page_test.dart` | Sesión 8: el panel muestra indicadores y gráficas, el filtro por tipo actualiza el conteo, aparece la línea de saldo (Reto 1) y el botón copia el CSV al portapapeles (Reto 3) |
| `auth/mocktail_auth_bloc_test.dart` | Sesión 9: `AuthBloc` con `mocktail` — login correcto, fallo de credenciales traducido, sesión restaurada desde el stream y cierre de sesión (verifica las llamadas) |
| `weather/mocktail_weather_bloc_test.dart` | Sesión 9: `WeatherBloc` con `mocktail` — éxito (`Loading`→`Ready`) y `timeout` (`Loading`→`Failure`), sin llamar a Open-Meteo |
| `dashboard/dashboard_edge_test.dart` | Sesión 9: casos límite del cálculo — un filtro sin coincidencias da panel vacío y un período con más egresos que ingresos da saldo negativo |
| `weather/weather_failure_messages_test.dart` | Sesión 9: todo motivo de error del clima tiene un mensaje no vacío y el motivo de red conserva su texto |
| `rules/firestore.rules.test.mjs` (Node) | Sesión 9 · Reto 1: reglas de Firestore sobre el emulador — lectura propia, lectura ajena, sesión anónima, alta válida, monto no positivo, tipo fuera de catálogo y autor falsificado |
| `wallet/financial_health_test.dart` | Sesión 10: `FinancialHealth.fromSummary` — niveles por tasa de ahorro (excelente/buena/ajustada/riesgo), sin datos, gasto sin ingresos y consejos no vacíos |
| `wallet/financial_health_card_test.dart` | Sesión 10: la tarjeta muestra nivel y porcentaje cuando el saldo es visible y los oculta (candado) cuando está oculto |
| `core/app_flavor_test.dart` | Sesión 10 · Reto 3: `AppFlavor.fromName` (alias de dev, caída a prod), sufijos de `applicationId`/título y `current` por defecto prod |

\* La prueba del saldo de la Sesión 1 se reemplazó por `movements_bloc_test.dart`,
que cubre el mismo flujo de carga y además alta, baja y limpieza.

Las tres pruebas obligatorias del D1 (estado inicial, alta y baja) están en
`movements_bloc_test.dart`.

## Errores frecuentes

- **`flutter test` falla con `ProviderNotFoundException`:** la prueba de widget debe
  construir el árbol con `BlocProvider<MovementsBloc>` por encima de la pantalla.
- **El bloc emite dos veces el mismo estado:** falta un campo en `props` de alguna
  entidad o estado; completa `Equatable`.
- **La prueba se cuelga:** usa `InMemoryWalletRepository(latency: Duration.zero)` en
  las pruebas para no esperar la latencia simulada.
- **La app abre con "Firebase: no configurado":** es el modo local previsto; no es un
  error.
- **El clima no carga o da timeout:** revisa la conexión y que `OPEN_METEO_BASE_URL`
  apunte a un host válido; el `.timeout` se dispara con hosts lentos o inválidos.
- **La clave de API no debe estar en el código ni en el README:** se inyecta solo con
  `--dart-define=OPEN_METEO_API_KEY=...` y se envía como `Authorization: Bearer`.
- **Una prueba del panel no encuentra una gráfica de más abajo:** el `ListView` solo
  construye lo visible; usa `tester.scrollUntilVisible(...)` antes de buscar la línea de
  saldo o el botón de exportar.
- **El saldo del panel no coincide con el de la billetera:** el panel tiene un filtro
  activo (tipo o rango); revisa el período seleccionado.
- **La prueba de integración falla con «No supported devices connected»:** necesita un
  emulador o dispositivo; arráncalo antes y usa `-d <id>`. No la reemplaces por una
  prueba de widget.
- **Las pruebas de reglas no corren:** requieren el emulador de Firestore; lánzalas con
  `firebase emulators:exec --only firestore --project demo-wallet "npm test"` desde la
  raíz (usa el proyecto `demo-*` para no tocar producción).
- **`gitleaks` marca la API key de Firebase:** no es un secreto (es un identificador
  público de cliente); está registrada con justificación en `.gitleaks.toml`.
- **`Keystore file not found` al compilar el release:** `storeFile` en
  `key.properties` es relativo a `android/app/`; usa `../keystore/wallet-unsaac.jks`.
  Si falta `key.properties`, el release se firma con debug (no publicable en Play).
- **Una prueba de la home no encuentra «Últimos movimientos» o el estado vacío:**
  desde la Sesión 10 la tarjeta de salud financiera desplaza contenido fuera del
  `ListView` perezoso; usa `tester.scrollUntilVisible(...)` antes de buscarlo.
- **La cinta «DEV» aparece en la app:** se compiló con `--dart-define=FLAVOR=dev`;
  para producción omite la bandera o usa `FLAVOR=prod`.

## Referencias

- Angelov, F. (2025). *flutter_bloc*, *bloc_test*, *equatable* — https://pub.dev
- Bloc Library. *Bloc concepts*, *Modeling state*, *Testing* — https://bloclibrary.dev
- Dart Team. *Class modifiers* — https://dart.dev/language/class-modifiers
- Google. *Add Firebase to your Flutter app* — https://firebase.google.com/docs/flutter/setup
- Flutter Team. *Testing Flutter apps* — https://docs.flutter.dev/testing/overview
- Flutter Team. *go_router*, *Navigation and routing*, *Deep linking* — https://pub.dev/packages/go_router · https://docs.flutter.dev/ui/navigation
- Firebase. *cloud_firestore*, *Data model*, *Security rules*, *Order and limit data*, *Offline data* — https://pub.dev/packages/cloud_firestore · https://firebase.google.com/docs/firestore
- OWASP Foundation. *Authentication cheat sheet*, *Secrets management cheat sheet* — https://cheatsheetseries.owasp.org
- Dart Team. *http*, *Future.timeout*, *String.fromEnvironment*, *Uri class* — https://pub.dev/packages/http · https://api.dart.dev
- Open-Meteo. *Documentation* — https://open-meteo.com/en/docs
- ExchangeRate-API. *Open access (open.er-api.com)* — https://www.exchangerate-api.com/docs/free
- MDN Web Docs. *HTTP response status codes* — https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status
