# Checklist de publicación (E4 · Sesión 10)

## Firma y compilación

| # | Verificación | Estado |
|---|---|---|
| 1 | `versionCode` incrementado (`10.0.0+10`) | ✅ |
| 2 | Keystore generado y respaldado fuera del repo | ✅ |
| 3 | `android/key.properties` fuera de git | ✅ (`git check-ignore`) |
| 4 | Firma release condicional en `build.gradle.kts` | ✅ |
| 5 | AAB compilado (`--release --obfuscate`) | ✅ |
| 6 | AAB verificado con `bundletool` | ✅ |

## Play Console (administrativo)

| # | Verificación | Estado |
|---|---|---|
| 7 | App creada en Play Console | ⏳ cuenta de desarrollador |
| 8 | Ficha completa (ícono, gráfico, capturas, contacto) | ⏳ |
| 9 | Seguridad de datos y clasificación | ⏳ |
| 10 | Pista interna con AAB | ⏳ |
| 11 | Instalación desde Play verificada | ⏳ |

> Los pasos 7-11 requieren una cuenta de desarrollador de Google Play (pago
> único). El AAB firmado y verificado ya está listo para subir; la creación de la
> app y la pista interna son administrativas y se documentan en
> `docs/publicacion.md`.

## Entrega E4

| # | Verificación | Estado |
|---|---|---|
| 12 | Manual de usuario y manual técnico | ✅ |
| 13 | Guion de video y estructura de póster | ✅ |
| 14 | README con comandos de build y verificación | ✅ |
| 15 | Sustentación individual preparada | ✅ |

## Calidad (base S9 + novedades S10)

- `flutter analyze`: sin observaciones.
- Pruebas: **149** aprobadas (136 base + 13 de la Sesión 10).
- Reglas de Firestore publicadas (Sesión 5/9).
