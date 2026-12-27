import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/app_flavor.dart';

void main() {
  group('AppFlavor.fromName', () {
    test('reconoce el entorno de desarrollo por varios alias', () {
      for (final raw in ['dev', 'DEV', ' development ', 'Desarrollo']) {
        expect(AppFlavor.fromName(raw), AppFlavor.dev);
      }
    });

    test('cualquier otro valor cae a producción', () {
      for (final raw in ['prod', 'production', '', 'otro']) {
        expect(AppFlavor.fromName(raw), AppFlavor.prod);
      }
    });

    test('dev y prod usan applicationId y título distintos', () {
      expect(AppFlavor.dev.applicationIdSuffix, '.dev');
      expect(AppFlavor.prod.applicationIdSuffix, '');
      expect(AppFlavor.dev.labelSuffix, ' · DEV');
      expect(AppFlavor.prod.labelSuffix, '');
      expect(AppFlavor.dev.isDev, isTrue);
      expect(AppFlavor.prod.isDev, isFalse);
    });

    test('current por defecto es producción (sin --dart-define)', () {
      // En las pruebas no se define FLAVOR, así que el valor por defecto aplica.
      expect(AppFlavor.current, AppFlavor.prod);
    });
  });
}
