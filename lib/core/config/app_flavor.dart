/// Entorno de ejecución de la app (Sesión 10, Reto 3).
///
/// El entorno se inyecta en compilación con `--dart-define=FLAVOR=dev` (o
/// `prod`), sin recompilar código fuente distinto. A nivel de Gradle, cada
/// flavor usa un `applicationId` distinto (ver `docs/manual_tecnico.md`), de modo
/// que `dev` y `prod` se instalan como apps separadas y **no mezclan datos**:
/// cada `applicationId` tiene su propio sandbox en el dispositivo y su propia
/// app en Firebase.
enum AppFlavor {
  dev,
  prod;

  /// Flavor activo, leído de `--dart-define=FLAVOR=...`. Por defecto `prod`,
  /// para que una compilación sin bandera sea siempre la de producción.
  static AppFlavor get current {
    const raw = String.fromEnvironment('FLAVOR', defaultValue: 'prod');
    return AppFlavor.fromName(raw);
  }

  static AppFlavor fromName(String raw) {
    return switch (raw.trim().toLowerCase()) {
      'dev' || 'development' || 'desarrollo' => AppFlavor.dev,
      _ => AppFlavor.prod,
    };
  }

  bool get isDev => this == AppFlavor.dev;

  /// Sufijo visible en el título para distinguir el entorno de un vistazo.
  String get labelSuffix => isDev ? ' · DEV' : '';

  /// Sufijo del `applicationId` que usa Gradle en cada flavor.
  String get applicationIdSuffix => isDev ? '.dev' : '';

  /// Nombre legible del entorno.
  String get displayName => isDev ? 'Desarrollo' : 'Producción';
}
