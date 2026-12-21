import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/company_row.dart';

void main() {
  test(
    'las iniciales de la empresa saltan C.A., de y lo que va tras la coma',
    () {
      expect(companyInitials('Inversiones Orinoco Digital, C.A.'), 'IO');
      expect(companyInitials('Bodegón de La Esquina C.A.'), 'BE');
      expect(companyInitials('Ávila Comercial'), 'AC');
      expect(companyInitials('EXICOL C.A'), 'E');
    },
  );
}
