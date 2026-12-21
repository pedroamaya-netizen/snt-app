import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/presentation/widgets/certificate_review_section.dart';

void main() {
  test(
    'la fe de vida del core se muestra como verificacion de identidad',
    () {
      expect(reviewNoteLabel('Fe de vida'), 'Verificación de identidad');
      expect(reviewNoteLabel(' fe de vida '), 'Verificación de identidad');
    },
  );

  test('las demas observaciones pasan sin cambios', () {
    expect(reviewNoteLabel('Documento de identidad'), 'Documento de identidad');
    expect(reviewNoteLabel('Comprobante de RIF'), 'Comprobante de RIF');
  });
}
