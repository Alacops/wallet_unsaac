# Manual técnico — Wallet UNSAAC

## Arquitectura

Arquitectura limpia por features (`lib/features/<feature>/`), cada una con sus
capas:

- **domain**: entidades y contratos (repositorios, fallas). Sin Flutter ni
  Firebase. Aquí vive la lógica calculable y testeable (saldos, panel, salud
  financiera, CSV).
- **data**: implementaciones de los repositorios (Firestore, Firebase Auth,
  Open-Meteo, open.er-api) y *mappers* que traducen entre el mundo externo y el
  dominio.
- **presentation**: blocs/cubits (estado) y widgets/pages (interfaz). La interfaz
  no calcula ni habla con el repositorio: envía eventos y pinta estados.

Transversal: `lib/core/` (tema, enrutador con GoRouter, configuración, utilidades
como `MoneyFormat`).

### Gestión de estado

- **BLoC/Cubit** (`flutter_bloc`): `MovementsBloc` (historial reactivo),
  `AuthBloc` (sesión), `WeatherBloc`, `ExchangeBloc`, `ThemeCubit`,
  `PrivacyCubit`.
- Los repositorios se inyectan con `RepositoryProvider` y son sustituibles en las
  pruebas (dobles en memoria y *mocks* con mocktail).

## Configuración

- **Firebase**: `firebase_options.dart` (generado por FlutterFire). El
  `google-services.json` **no** se versiona. Si Firebase no está configurado, la
  app corre en modo local (repositorios en memoria).
- **Firestore**: colección por usuario `users/{uid}/transactions/{txId}` con
  reglas que validan autor, monto y catálogo (ver `firestore.rules` y
  `docs/seguridad.md`).

## Pruebas

- **149 pruebas** (unitarias, de bloc y de widget) + 1 prueba de integración.
- Mocks con `mocktail`, blocs con `bloc_test`, integración con `integration_test`.
- Cobertura: ver `docs/cobertura.md` (`flutter test --coverage`).
- Rendimiento: ver `docs/informe_rendimiento.md` (benchmark del cálculo del panel
  y `RepaintBoundary` en las gráficas y en el anillo de salud financiera).

Comandos:

```bash
flutter pub get
flutter analyze
flutter test
flutter test --coverage
```

## Build y firma (release)

Ver `docs/publicacion.md`. Resumen:

```bash
flutter build appbundle --release \
  --obfuscate --split-debug-info=build/symbols
```

La firma se configura en `android/app/build.gradle.kts`, que lee
`android/key.properties` (fuera de git). La plantilla sin secretos es
`android/key.properties.example`.

## Flavors de entorno (Reto 3)

El entorno activo se inyecta en compilación con `--dart-define` y lo lee
`lib/core/config/app_flavor.dart`:

```bash
flutter run --dart-define=FLAVOR=dev    # entorno de desarrollo (cinta "DEV")
flutter run --dart-define=FLAVOR=prod   # producción (por defecto)
```

`AppFlavor` expone el nombre, el sufijo de título (`· DEV`) y el sufijo de
`applicationId` (`.dev`). En producción no hay cinta ni sufijos.

### Receta Gradle para `applicationId` distinto

Para que `dev` y `prod` se instalen como apps **separadas** (sandboxes distintos,
sin mezclar datos), se definen *product flavors* en `android/app/build.gradle.kts`:

```kotlin
android {
    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "Wallet UNSAAC DEV")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "Wallet UNSAAC")
        }
    }
}
```

Compilación por flavor:

```bash
flutter build appbundle --release --flavor prod --dart-define=FLAVOR=prod
flutter build appbundle --release --flavor dev  --dart-define=FLAVOR=dev
```

**Nota de implementación.** Esta receta se documenta aquí pero **no** está activa
en el `build.gradle.kts` versionado, por dos razones prácticas:

1. Con *product flavors* activos, `flutter build appbundle` **exige** `--flavor`,
   lo que rompería el comando de una sola línea usado para el AAB de E4.
2. El plugin `google-services` requiere un cliente registrado en Firebase para el
   `applicationId` con sufijo `.dev` (`pe.edu.unsaac.wallet_unsaac.dev`); sin
   registrar ese app, el build del flavor `dev` falla.

Por eso la separación de entornos se implementa y se prueba a nivel de app
(`AppFlavor` vía `--dart-define`, con cinta "DEV" y título distinto), y la
separación a nivel de `applicationId` queda documentada como el paso de
despliegue a producción, que requiere registrar el app `dev` en Firebase. Así el
entregable central (AAB firmado) se compila con un solo comando.

## Integración continua (Reto 2)

`.github/workflows/ci.yml`:

- **analyze-test** (siempre): `dart format`, `flutter analyze`, `flutter test`.
- **build-aab** (rama de release): reconstruye el keystore y `key.properties`
  desde **secretos del repositorio** (nunca versionados), compila el AAB firmado
  y ofuscado en un entorno limpio, y publica el AAB y los símbolos como
  artefactos.

Secretos requeridos (Settings → Secrets and variables → Actions):
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`,
`ANDROID_KEY_ALIAS`.
