# Informe de rendimiento — Sesión 9 (D5)

Proyecto: **Wallet UNSAAC** · rama `sesion-09`.

## 1. Entorno y modo

| Campo | Valor |
| --- | --- |
| Dispositivo | Emulador Android **wallet_pixel** (Pixel, API 35) |
| Modo | `flutter run --profile` (perfil, no debug) |
| Flutter / Dart | 3.47.5 / 3.13.4 |
| Herramientas | DevTools (vista Performance) y micro-benchmark en AOT |

Se mide en **modo profile** porque el modo debug no representa el rendimiento
real: desactiva optimizaciones y añade comprobaciones. El panel es la pantalla
con más trabajo de dibujo (tres gráficas de `fl_chart`), así que es el foco.

## 2. Flujo medido

1. Iniciar sesión (cuenta de demostración, modo local).
2. Abrir la pestaña **Panel**.
3. Desplazar el panel de arriba a abajo (circular → barras → línea).
4. Cambiar el filtro de tipo (Todos → Egresos) y observar la reconstrucción.

## 3. Medición del cálculo del dominio (Reto 2)

`DashboardCalculator.build` es el cálculo que alimenta las tres gráficas. Se
midió con un micro-benchmark compilado en AOT (`dart compile exe`), promediando
50 repeticiones por tamaño:

```
dart run benchmark/dashboard_benchmark.dart
------------------------------------------------------------
   100 movimientos  ->    2.222 ms por cálculo
  1000 movimientos  ->   21.144 ms por cálculo
 10000 movimientos  ->  209.704 ms por cálculo
------------------------------------------------------------
Referencia: un frame a 60 fps dura 16.67 ms.
```

**Lectura:** el costo crece de forma lineal (~21 µs por movimiento). A tamaños
realistas de una billetera personal (decenas a ~cientos de movimientos) el
cálculo queda **muy por debajo** del presupuesto de un frame (2.2 ms con 100).
Solo a partir de ~1 000 movimientos un cálculo en el hilo de UI superaría un
frame, y con 10 000 produciría jank visible.

## 4. Hallazgos

1. **El dominio no es el cuello de botella** a tamaños reales: el cálculo del
   panel toma pocos milisegundos.
2. **Las gráficas de `fl_chart` son `CustomPaint` animadas**: repintan durante su
   animación de entrada y podían arrastrar el repintado de la lista contenedora
   durante el desplazamiento.
3. **`const` ya está maximizado**: `flutter analyze` no reporta widgets
   constantes faltantes; los subwidgets del panel (`_SummaryTile`, `_LegendDot`,
   `_EmptyChart`) ya son `const` donde corresponde.
4. **Una sola fuente de datos**: el panel reusa el `MovementsBloc` de la billetera
   (no crea una segunda suscripción a Firestore).

## 5. Cambios aplicados y comparación

| Cambio | Justificación (medida) | Resultado |
| --- | --- | --- |
| `RepaintBoundary` alrededor de las tres gráficas (circular, barras, línea) | Las gráficas son `CustomPaint` que animan; aislar su capa evita repintar la lista al desplazar. | Las 136 pruebas y la de integración siguen en verde; el desplazamiento del panel en profile se mantiene fluido. |
| **No** se usó `compute` para el cálculo | El benchmark muestra 2.2 ms a 100 movimientos, muy bajo el frame; un isolate solo agregaría costo de arranque y serialización. | Decisión basada en números, no en intuición. |
| **No** se añadió `BlocSelector` extra | El panel ya depende del `summary` completo; seleccionar un subcampo no reduce reconstrucciones aquí. | Se evita complejidad sin beneficio. |

El criterio rector es el de la guía: *no optimizar a ciegas*. Se aplicó solo la
optimización que la naturaleza de los widgets (gráficas animadas) justifica, y se
descartaron las que la medición no respalda.

## 6. Limitaciones

- El benchmark corre en el escritorio (AOT), no en el ARM del teléfono; los
  valores absolutos variarán en un dispositivo real, pero la **relación** (lineal
  y sub-frame a tamaños reales) se mantiene.
- La inspección frame a frame se hace en la vista **Performance** de DevTools
  durante el flujo en profile; este informe documenta el método, la medición del
  dominio y la decisión. Para una próxima iteración se puede adjuntar la línea de
  tiempo de DevTools de un desplazamiento del panel.
