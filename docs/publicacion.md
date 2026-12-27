# Publicación en Google Play — Wallet UNSAAC

Guía del cierre de la Unidad Didáctica II (Entregable E4, Sesión 10): firma del
App Bundle, verificación y publicación controlada en la pista de prueba interna.

## 1. Versionado

`pubspec.yaml` usa `version: 10.0.0+10`.

- `versionName` = `10.0.0` (lo que ve el usuario).
- `versionCode` = `10` (lo que Google Play usa para ordenar versiones).

Cada subida a Play necesita un `versionCode` **mayor**. No se reutiliza ni se
reduce: si Play rechaza un AAB, se corrige y se vuelve a subir incrementando el
`versionCode`.

## 2. Firma (keystore)

El almacén de claves y las credenciales **no se versionan** (ver `.gitignore`):

| Archivo | Estado | Propósito |
|---|---|---|
| `android/keystore/wallet-unsaac.jks` | local, ignorado | almacén de claves de release |
| `android/key.properties` | local, ignorado | contraseñas y alias reales |
| `android/key.properties.example` | versionado | plantilla sin secretos |

Generación del keystore (una sola vez; si se pierde, no se pueden publicar
actualizaciones con la misma firma):

```bash
keytool -genkeypair -v \
  -keystore android/keystore/wallet-unsaac.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias wallet-unsaac
```

`android/app/build.gradle.kts` lee `key.properties` si existe y firma el release
con la clave correspondiente; si no existe, cae a la firma de depuración para no
bloquear el desarrollo. **Nunca se publica en Play un AAB firmado con debug.**

## 3. Compilar el AAB

```bash
flutter clean
flutter pub get
flutter build appbundle --release \
  --obfuscate --split-debug-info=build/symbols
```

- AAB: `build/app/outputs/bundle/release/app-release.aab`
- Símbolos: `build/symbols/` (permiten desofuscar stack traces; **no** se suben
  a un repositorio público, pero se conservan para depurar reportes de fallos).

## 4. Verificar con bundletool

`bundletool` inspecciona el AAB y genera un APK universal para instalar en un
dispositivo. No reemplaza la prueba desde Play, pero confirma que el paquete es
instalable:

```bash
java -jar bundletool.jar build-apks \
  --bundle=build/app/outputs/bundle/release/app-release.aab \
  --output=build/wallet.apks --mode=universal

java -jar bundletool.jar install-apks --apks=build/wallet.apks
```

## 5. Play Console (pasos administrativos)

Estos pasos se hacen en la consola web con una cuenta de desarrollador (requiere
pago único). Para el curso basta la **pista de prueba interna**; la publicación
pública es opcional (Reto 1).

1. **Crear app**: nombre, idioma, formato (app), categoría (Finanzas).
2. **Ficha de la aplicación**: nombre y descripción, ícono 512×512, gráfico
   destacado 1024×500, capturas reales, correo de contacto y, si se publica,
   política de privacidad. Verificar que `targetSdk` cumpla el requisito vigente.
3. **Seguridad de los datos** y **clasificación de contenido** (ver abajo).
4. **Pruebas → Prueba interna**: crear versión, subir `app-release.aab`, agregar
   testers por correo, enviar el enlace y instalar desde Play con una cuenta
   tester.

### Seguridad de los datos (declaración)

| Dato | Uso | Compartido con terceros |
|---|---|---|
| Correo | Autenticación (Firebase Auth) | No |
| Movimientos | Funcionalidad (historial del usuario) | No |
| Ubicación aproximada (Cusco) | Clima (Open-Meteo) | No |

La declaración debe coincidir con el comportamiento real de la app y con la
política de privacidad. La revisión de seguridad se contrasta con el MASVS de
OWASP (ver `docs/seguridad.md`).

## 6. Verificar la instalación

- Abrir la app instalada desde Play.
- Iniciar sesión, crear un movimiento, consultar el clima y abrir el panel.
- Confirmar que las reglas de Firestore están publicadas.
- Revisar que no haya crashes ni datos de demostración expuestos.
- Guardar captura de la instalación y de la pista interna (evidencia E4).

## Errores frecuentes

- **`Keystore file not found`**: la ruta de `storeFile` es relativa a
  `android/app/`. Por eso `../keystore/wallet-unsaac.jks`.
- **AAB firmado con debug**: ocurre si falta `android/key.properties`. Play lo
  rechaza. Verificar que el archivo exista antes de compilar el release.
- **`versionCode` repetido**: Play rechaza una subida con un `versionCode` ya
  usado. Incrementar el número en `pubspec.yaml`.
- **El AAB no se instala directo**: un `.aab` no es instalable; se usa Play o
  `bundletool` para generar el APK por dispositivo.
- **Pérdida del keystore**: sin él no se pueden publicar actualizaciones con la
  misma firma. Guardar copia del `.jks` y de las contraseñas fuera del equipo.
