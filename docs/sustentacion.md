# Guion de sustentación individual — Wallet UNSAAC (E4)

Respuestas preparadas para defender el proyecto. La idea no es memorizar, sino
poder explicar **por qué** se tomó cada decisión y señalar el archivo donde vive.

---

## Las 7 preguntas de la guía (Paso 13)

### 1. ¿Por qué esta arquitectura?
Uso **Clean Architecture por features** (`domain` / `data` / `presentation`). La
regla de dependencia apunta siempre al dominio: la presentación conoce el
**contrato** `WalletRepository`, no la implementación. El dominio no importa
Flutter ni Firebase.

- **Ventaja 1 — se prueba sin interfaz ni red:** la lógica (saldos, panel, salud
  financiera, CSV) son funciones puras; se verifican en milisegundos.
- **Ventaja 2 — se cambia la fuente sin tocar la UI:** pasé de datos en memoria a
  Cloud Firestore sin modificar las pantallas, porque ambos cumplen el mismo
  contrato (`app.dart` elige la implementación).
- **Ventaja 3 — por features:** cada módulo (auth, wallet, weather, exchange,
  dashboard) es independiente y localizable.

### 2. ¿Cómo se protege una colección por usuario?
Los movimientos viven en `users/{uid}/transactions/{txId}`: la **identidad es la
raíz** de la ruta. Las **reglas de Firestore** (`firestore.rules`) hacen el
trabajo en el **servidor**, no en el cliente:

- `signedIn()` exige `request.auth != null`.
- `owns(uid)` compara `request.auth.uid` con el `uid` de la ruta → **aislamiento**:
  nadie lee ni escribe la colección de otro.
- `validTransaction()` valida claves permitidas, tipos, rango del monto y catálogo.
- `validAuthor()` + `auditPreserved()`: `createdBy` debe ser el propio `uid` y
  `createdAt`/`createdBy` son **inmutables** al editar → la autoría no se falsifica.

Se probó con `@firebase/rules-unit-testing` sobre el **emulador** (7 pruebas:
lectura propia/ajena, anónimo, alta válida, monto no positivo, tipo inválido,
autor falsificado). La caché offline **no** reemplaza a las reglas.

### 3. ¿Por qué un bloc y no `setState`?
`setState` sirve para estado **local** de un widget. Aquí el estado es
**compartido** (saldo, lista, sesión) y debe sobrevivir a reconstrucciones y ser
**testeable**. Con **BLoC**:

- La UI **envía eventos** y **pinta estados**; no contiene lógica de negocio.
- Los estados son una jerarquía sellada (`MovementsInitial/Loading/Ready/Failure`)
  y un `switch` exhaustivo obliga a cubrir todos los casos.
- Se prueba con `bloc_test` (dado un evento, espero estos estados) sin interfaz.
- `Equatable` evita emisiones redundantes.

Con `setState` esa lógica quedaría atrapada en el widget, imposible de probar en
aislamiento y propensa a inconsistencias.

### 4. ¿Qué prueba cubre el error de red?
Varias, en capas:

- **Repositorio** (`weather/weather_repository_test.dart`): con `MockClient`
  simulo `SocketException` (red), `.timeout`, HTTP 500 (con reintento), 401/403
  (sin reintento) y JSON inválido; compruebo que cada caso se traduce al
  `WeatherFailureReason` correcto.
- **Bloc con mocktail** (`weather/mocktail_weather_bloc_test.dart`): el repo lanza
  `timeout` y verifico `WeatherLoading → WeatherFailure`, sin llamar a Open-Meteo.
- **Widget** (`weather/weather_card_test.dart`): la tarjeta muestra el mensaje y el
  botón «Reintentar» vuelve a llamar al repositorio.

Clave: el clima es una **fuente independiente**; si falla, el saldo y los
movimientos siguen funcionando.

### 5. ¿Cómo se firmó el AAB?
- Generé un **keystore** con `keytool` (RSA 2048): `wallet-unsaac.jks`.
- `android/app/build.gradle.kts` lee `android/key.properties` (fuera de git) y
  define un `signingConfig` de release **condicional**: si existe, firma con la
  clave; si no, cae a debug para no bloquear el desarrollo. **Nunca** se publica un
  AAB firmado con debug.
- Comando: `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols`.
- Lo verifiqué con `jarsigner -verify` → **jar verified** (firmante
  `CN=Alain Armando Condori Contreras`, huella coincidente con el keystore) y con
  `bundletool` (APK universal instalado en el emulador).
- El keystore y las contraseñas **no** se versionan (`.gitignore`); se respaldan
  aparte, porque sin ellos no se pueden publicar actualizaciones con la misma firma.

### 6. ¿Qué datos declara la app en Play?
Lo declarado coincide con el comportamiento real y con la política de privacidad:

| Dato | Uso | ¿Compartido? |
|------|-----|--------------|
| Correo | Autenticación (Firebase Auth) | No |
| Movimientos | Funcionalidad (historial del usuario) | No |
| Ubicación aproximada (Cusco) | Clima (Open-Meteo) | No |

La app no guarda la contraseña (la administra Firebase) y no vende ni comparte
datos con terceros. Detalle en `docs/publicacion.md`.

### 7. ¿Qué mejorarías con más tiempo?
- **Play App Signing** y publicación en producción real (hoy queda en pista interna).
- **Flavors a nivel de Gradle** con `applicationId` distinto y un app `dev`
  registrado en Firebase (hoy la separación de entornos es por `--dart-define`).
- Subir **cobertura** de la capa de datos de Firestore con pruebas de integración.
- **Internacionalización** (i18n) y accesibilidad (etiquetas semánticas).
- **Notificaciones** y metas de ahorro ligadas a la tarjeta de salud financiera.

---

## Repreguntas probables

### ¿Qué es el detalle novedoso y por qué lo agregaste?
La tarjeta de **salud financiera**: muestra la **tasa de ahorro** (saldo ÷
ingresos) en un anillo animado con un nivel (Excelente/Buena/Ajustada/En riesgo) y
un consejo. Es una métrica **estándar** de educación financiera, no un número
arbitrario. La lógica es una función pura en el dominio (`FinancialHealth`), con 7
pruebas; el anillo va en `RepaintBoundary` y **respeta la privacidad** (si ocultas
el saldo, se oculta el anillo). Aporta valor real sin acoplar la UI al cálculo.

### ¿`versionName` vs `versionCode`?
`versionName` (10.0.0) es lo que ve el usuario; `versionCode` (10) es un entero
que Play usa para **ordenar** versiones. Cada subida necesita un `versionCode`
**mayor**; no se reutiliza.

### ¿Qué es la ofuscación y para qué sirven los símbolos?
`--obfuscate` renombra el código Dart para dificultar la ingeniería inversa.
`--split-debug-info` guarda los **símbolos** aparte: permiten **desofuscar** un
stack trace de un fallo real. Los símbolos no se suben al repo público, pero se
conservan.

### ¿Por qué un AAB y no un APK?
El **AAB** (App Bundle) lo sube uno a Play, y Play genera un **APK optimizado por
dispositivo** (menos tamaño de descarga). El `.aab` no se instala directo; para
probar se usa `bundletool`.

### ¿Cómo maneja la CI los secretos? (Reto 2)
El workflow (`.github/workflows/ci.yml`) corre `analyze` y `test` siempre, y en la
rama de release reconstruye el keystore desde **secretos** del repositorio
(`ANDROID_KEYSTORE_BASE64`, etc.), compila el AAB firmado en un entorno limpio y
guarda el AAB y los símbolos como artefactos. Los secretos nunca se versionan.

### ¿Por qué no usaste `compute` para el panel?
Porque **medí antes de optimizar**. El benchmark de `DashboardCalculator.build`
da ~2 ms con 100 movimientos y ~21 ms con 1 000; a tamaños reales es sub-frame.
Agregar un isolate solo sumaría costo. Sí envolví las gráficas en
`RepaintBoundary` para aislar su repintado.

### ¿Qué pasa si pierdes el keystore?
No podría publicar actualizaciones de la misma app con la misma firma. Por eso lo
respaldé fuera del equipo junto con las contraseñas y las huellas SHA.

---

> **Cierre sugerido:** "Puedo abrir y explicar cualquier archivo del repositorio;
> las decisiones de diseño, el código, las pruebas y la publicación son propias."
