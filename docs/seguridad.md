# Checklist de seguridad — Sesión 9 (D5)

Proyecto: **Wallet UNSAAC** · rama `sesion-09`. Se contrasta con la checklist de
Firebase y con OWASP MASVS (controles de almacenamiento y de red del cliente).

## Checklist

| # | Control | Estado | Evidencia |
| --- | --- | --- | --- |
| 1 | Reglas de Firestore publicadas (no en modo de prueba) | ✅ | `firestore.rules` con `rules_version = '2'` y `allow` condicionados. |
| 2 | Aislamiento por `uid` | ✅ | `owns(uid)` exige `request.auth.uid == uid` en lectura, escritura y borrado. |
| 3 | Validación de campos en el servidor | ✅ | `validTransaction()` fija claves permitidas, tipos, rango de monto y catálogo de `type`. |
| 4 | Autoría no falsificable | ✅ | `validAuthor()` exige `createdBy == request.auth.uid`; `auditPreserved()` hace inmutables `createdAt` y `createdBy`. |
| 5 | Reglas probadas sin tocar producción | ✅ | `test/rules/` con `@firebase/rules-unit-testing` sobre el **emulador** (Reto 1): 7 pruebas en verde. |
| 6 | Claves y URLs por `--dart-define`, no hardcodeadas | ✅ | `lib/core/config/api_config.dart` usa `String.fromEnvironment`. |
| 7 | Sin tokens ni secretos en logs ni capturas | ✅ | Los blocs solo muestran mensajes estables (`AuthMessages`, `WeatherMessages`); nunca el código crudo del SDK. |
| 8 | `.gitignore` cubre credenciales | ✅ | Ignora `google-services.json`, `*.jks`, `*.keystore`, `serviceAccountKey.json`, `key.properties`. |
| 9 | Escaneo de secretos del historial | ✅ | `gitleaks` sobre los 42 commits (Reto 3): 1 hallazgo analizado y resuelto (ver abajo). |
| 10 | Ofuscación del release documentada | ✅ | `flutter build apk --release --obfuscate --split-debug-info=build/symbols` (ver `docs/informe_rendimiento.md`). |

## Hallazgos y correcciones priorizadas

### Seguridad (primero)

1. **API key de Firebase en el historial** — `gitleaks` detectó
   `AIzaSy…KRnI` en `lib/firebase_options.dart` (commit de la Sesión 3,
   regla `gcp-api-key`).
   **Análisis:** la API key de un cliente Firebase **no es un secreto**. Es un
   identificador público que FlutterFire incrusta en toda app Firebase; la
   seguridad no depende de ocultarla
   ([Firebase: Learn about using and managing API keys](https://firebase.google.com/docs/projects/api-keys)).
   La protección real son las **reglas de Firestore** (controles 1–4, probados
   en el Reto 1) y las **restricciones de la clave** en Google Cloud.
   **Decisión:** no se reescribe el historial (la clave es pública) ni se rota.
   Se registra la excepción de forma explícita en `.gitleaks.toml` con su
   justificación, de modo que los escaneos futuros queden limpios y la decisión
   quede documentada. **Mitigación recomendada:** restringir la clave en Google
   Cloud (apps y APIs permitidas) como defensa en profundidad.

### Pruebas inestables (segundo)

2. Ninguna detectada: las 136 pruebas unitarias/widget y la de integración pasan
   de forma determinista (los repositorios en memoria usan `latency: Duration.zero`).

### Rendimiento (tercero)

3. `DashboardCalculator.build` crece de forma lineal; a volúmenes realistas es
   sub-frame. Ver la decisión sobre `compute` en `docs/informe_rendimiento.md`.

## Comando de escaneo

```bash
# Historial completo (no toca producción)
gitleaks git -c .gitleaks.toml .

# Árbol de trabajo (código fuente)
gitleaks dir -c .gitleaks.toml lib
```

Resultado tras registrar la excepción justificada: **no leaks found** en el
historial y en el código fuente.
