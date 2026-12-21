/// Rutas nombradas de Wallet UNSAAC.
///
/// Centralizar las rutas evita cadenas mágicas repartidas por la app y facilita
/// que las pruebas naveguen por nombre. Cada ruta tiene un `path` y un `name`;
/// el nombre se usa con `goNamed` y `pushNamed`. El detalle usa `/movement/:id`,
/// un parámetro de ruta.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String profile = '/profile';
  static const String trash = '/trash';
  static const String movementDetail = '/movement/:id';

  static const String splashName = 'splash';
  static const String loginName = 'login';
  static const String registerName = 'register';
  static const String homeName = 'home';
  static const String dashboardName = 'dashboard';
  static const String profileName = 'profile';
  static const String trashName = 'trash';
  static const String movementDetailName = 'movementDetail';
}
