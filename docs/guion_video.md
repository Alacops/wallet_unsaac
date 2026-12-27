# Guion del video de demostración (E4) — Wallet UNSAAC

Duración objetivo: 3 a 5 minutos. No se evalúa la edición, sino que el producto
funcione y que se expliquen las decisiones. Grabar sobre el dispositivo/emulador
con la app ya instalada (idealmente desde la pista interna de Play).

| # | Tiempo | Escena | Qué se dice |
|---|---|---|---|
| 1 | 0:00–0:20 | Portada | Nombre del proyecto, autor (Alain Armando Condori Contreras · 021501), curso IF616BIN y docente. |
| 2 | 0:20–0:45 | Acceso | Inicio de sesión con Firebase Auth. Mencionar que la app no guarda la contraseña. |
| 3 | 0:45–1:30 | Billetera | Saldo, ingresos y egresos. Mostrar el botón del ojo (privacidad). Registrar un movimiento con el formulario. |
| 4 | 1:30–2:10 | Salud financiera (novedad) | Explicar el anillo de tasa de ahorro y el nivel (Excelente/Buena/Ajustada/En riesgo). Es un cálculo del dominio, testeado. |
| 5 | 2:10–2:50 | Panel | Indicadores, gráfico circular por categoría, barras por mes, línea de saldo. Filtros y exportación CSV. |
| 6 | 2:50–3:20 | Clima y tipo de cambio | Dos fuentes REST independientes, con caché y manejo de errores. |
| 7 | 3:20–4:10 | Publicación | Mostrar el AAB firmado, `bundletool` instalando el APK universal y, si aplica, la pista interna en Play Console. |
| 8 | 4:10–4:40 | Calidad | `flutter analyze` limpio, 149 pruebas, cobertura, ofuscación con símbolos. |
| 9 | 4:40–5:00 | Cierre | Aprendizajes y qué se mejoraría con más tiempo. |

## Decisiones a destacar en la defensa

- Arquitectura limpia por features; la interfaz no calcula ni habla con el
  repositorio.
- Colección por usuario protegida con reglas de Firestore.
- BLoC en vez de `setState` para estado compartido y testeable.
- Prueba del error de red con `mocktail` y `bloc_test`.
- Firma del AAB con keystore fuera de git; símbolos de ofuscación aparte.
- Datos declarados en Play (correo, movimientos, clima) acordes a la realidad.
