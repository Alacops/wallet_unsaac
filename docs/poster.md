# Estructura del póster (E4) — Wallet UNSAAC

Formato sugerido: A1 vertical. Secciones:

## Encabezado
- Logos UNSAAC y EPIIS.
- Título: **Wallet UNSAAC — Finanzas personales**.
- Autor: Alain Armando Condori Contreras · 021501 · IF616BIN · 2026-II.
- Docente: Mtro. Ing. Yover Collantes Valer.

## Problema
Los estudiantes necesitan controlar ingresos y egresos de forma simple, con
indicadores que les ayuden a decidir, sin planillas dispersas.

## Usuario
Estudiante universitario que registra sus movimientos y quiere entender su
situación financiera de un vistazo.

## Solución
App Flutter con registro de movimientos, saldo con privacidad, **salud financiera**
(tasa de ahorro con niveles y consejos), panel con gráficas, clima y tipo de
cambio, tema y color personalizables.

## Arquitectura
- Clean Architecture por features (domain / data / presentation).
- BLoC para el estado; GoRouter para la navegación protegida.
- Firebase Auth + Cloud Firestore (colección por usuario con reglas).
- Dos APIs REST externas (Open-Meteo, open.er-api) con caché y manejo de errores.

Diagrama: cliente Flutter → repositorios → (Firestore / Auth / REST).

## Calidad y publicación
- `flutter analyze` sin observaciones · **149 pruebas** + integración.
- Cobertura y reporte de rendimiento (benchmark + RepaintBoundary).
- Revisión de seguridad (reglas en emulador, gitleaks, MASVS).
- **AAB firmado y ofuscado**, verificado con bundletool; pista interna de Play.

## Evidencias
Capturas de la app (billetera, salud financiera, panel), del AAB y de la pista
interna. Código QR al repositorio y al video.

## Aprendizajes
Firma y versionado para Play, separación de entornos (flavors), CI con secretos,
y la importancia de calcular en el dominio para poder probar y defender el código.
