# Manual de usuario — Wallet UNSAAC

Wallet UNSAAC es un aplicativo de finanzas personales del curso Desarrollo de
Software II (IF616BIN). Permite registrar ingresos y egresos, ver el saldo,
consultar el clima y el tipo de cambio, y analizar tus finanzas en un panel.

## Acceso

1. Abre la app. En la pantalla de inicio de sesión ingresa tu correo y
   contraseña, o regístrate si es tu primera vez.
2. La sesión la administra Firebase Authentication; la app no guarda tu
   contraseña.
3. Para salir, usa **Cerrar sesión** en la pestaña **Perfil**.

## Pantalla principal (Billetera)

- **Saldo disponible**: tu saldo del mes, con ingresos y egresos. El ícono del
  ojo oculta o muestra los importes (útil en público).
- **Salud financiera** (novedad de la Sesión 10): un anillo con tu **tasa de
  ahorro** (qué parte de tus ingresos te queda como saldo) y un nivel:
  - **Excelente**: ahorras 20 % o más.
  - **Buena**: entre 10 % y 20 %.
  - **Ajustada**: menos del 10 %.
  - **En riesgo**: gastas más de lo que ingresas.
  Cada nivel incluye un consejo. Si ocultas el saldo, el anillo también se oculta.
- **Últimos movimientos**: lista con búsqueda por título o categoría y filtro por
  tipo (Todos / Ingresos / Egresos).
- **Nuevo**: el botón flotante abre un formulario para registrar un movimiento
  (título, categoría, monto, tipo y fecha).
- Toca un movimiento para ver su **detalle**; desliza o usa el menú para
  **editar** o enviarlo a la **papelera** (borrado reversible).

## Clima y tipo de cambio

- **Clima**: toca la tarjeta para consultar el clima de Cusco (Open-Meteo). Si la
  red falla, la app muestra el último dato guardado.
- **Tipo de cambio**: consulta la cotización del dólar (fuente REST
  independiente).

## Panel

En la pestaña **Panel** encuentras indicadores (ingresos, egresos, saldo),
gráfico circular por categoría, barras de ingresos y egresos por mes, y la línea
de saldo acumulado. Puedes filtrar por tipo y rango de fechas, y exportar el
resumen por categoría a CSV.

## Personalización

- **Tema**: el botón del sol/luna recorre claro → oscuro → según el sistema. La
  preferencia se recuerda.
- **Color**: elige el color base de la app desde la pantalla principal.
- **Perfil**: toca tu inicial para editar el nombre para mostrar.

## Problemas frecuentes

- **No carga el clima o el tipo de cambio**: revisa tu conexión y vuelve a
  intentarlo; la app reintenta y, si hay caché, muestra el último dato.
- **«Tu sesión expiró»**: vuelve a iniciar sesión desde el aviso.
- **No veo mis movimientos**: desliza hacia abajo para refrescar; si el problema
  persiste, revisa tu conexión a Firebase.
