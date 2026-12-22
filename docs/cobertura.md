# Reporte de cobertura — Sesión 9 (D5)

Proyecto: **Wallet UNSAAC** · rama `sesion-09` · Flutter 3.47.5 / Dart 3.13.4.

## Cómo se genera

```bash
flutter test --coverage
# genera coverage/lcov.info
```

El resumen de líneas se obtiene parseando `coverage/lcov.info` (los registros
`DA:` cuentan líneas instrumentadas y ejecutadas). La cobertura mide **líneas
ejecutadas, no comportamiento**: se usa como termómetro, no como meta de 100 %.

## Resultado

| Métrica | Valor |
| --- | --- |
| Pruebas unitarias/widget | **136** en verde |
| Prueba de integración | 1 (flujo acceso → billetera → panel, en emulador) |
| Líneas cubiertas | **2061 / 2729** |
| Cobertura de líneas | **75.52 %** |
| Archivos instrumentados | 66 |

## Qué se priorizó

La cobertura se concentra donde vive la lógica y donde un error rompe el
comportamiento:

- **Dominio**: `DashboardCalculator`, `WalletSummary`, mensajes de error
  (`AuthMessages`, `WeatherMessages`), mappers.
- **Blocs**: `MovementsBloc`, `AuthBloc`, `WeatherBloc`, `ExchangeBloc` —
  incluidas las versiones con `mocktail` de la Sesión 9.
- **Caminos de error**: credenciales inválidas, `timeout`, filtro sin
  coincidencias, saldo negativo.

## Exclusiones justificadas (baja cobertura esperada)

Estas líneas no se persiguen con pruebas unitarias porque su valor se verifica
por otros medios o no aporta cubrirlas:

| Archivo | Cobertura | Por qué |
| --- | --- | --- |
| `data/repositories/firestore_wallet_repository.dart` | 0 % (0/87) | E/S real contra Cloud Firestore. Se valida con las **reglas automatizadas** (`test/rules/`, Reto 1) y la **prueba de integración**, no con dobles. |
| `data/repositories/firebase_auth_repository.dart` | 0 % (0/40) | Igual: envoltura del SDK de Firebase Auth. La lógica del flujo se prueba con el `InMemoryAuthRepository` y con `mocktail`. |
| `presentation/pages/trash_page.dart` | 3.8 % | Pantalla de papelera; se ejercita manualmente en el emulador. |
| `presentation/widgets/firebase_status_card.dart`, `unsaac_logo.dart` | <35 % | Widgets de diseño sin ramas lógicas. |
| `data/cache/weather_cache.dart` | 4.3 % | Envoltura de `SharedPreferences`; su efecto se observa en las pruebas del `WeatherBloc` con caché. |
| `core/config/*.dart` | <36 % | Constantes y estados de configuración. |

## Qué revisar en una próxima iteración

- `wallet_home_page.dart` (61.7 %): quedan ramas de la interfaz (estados de
  carga y vacío) que podrían cubrirse con más pruebas de widget.
- `in_memory_auth_repository.dart` (55.8 %): faltan los caminos de registro y de
  expiración simulada (Reto 3 de la Sesión 3).
