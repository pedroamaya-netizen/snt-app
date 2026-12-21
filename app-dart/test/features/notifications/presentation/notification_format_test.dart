import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/notifications/presentation/notification_format.dart';

void main() {
  group('notificationCategoryLabel', () {
    test('nombra las categorias que la app tiene', () {
      expect(notificationCategoryLabel('SEGURIDAD'), 'Seguridad');
      expect(notificationCategoryLabel('OBLIGACIONES'), 'Obligaciones');
      expect(notificationCategoryLabel('PAGOS'), 'Pagos');
    });

    test('no nombra lo que la app no ofrece (INI-39)', () {
      expect(notificationCategoryLabel('FISCALIZACION'), 'Aviso');
      expect(notificationCategoryLabel('CONSULTAS'), 'Aviso');
    });
  });
}
