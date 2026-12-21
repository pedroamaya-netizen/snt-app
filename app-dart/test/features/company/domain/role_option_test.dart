import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

void main() {
  const socio = RoleOption(code: '02', label: 'Socio');
  const autorizado = RoleOption(
    code: '06',
    label: 'Autorizado',
    preselected: true,
  );

  test('preselectedOf da el marcado por backend', () {
    expect(RoleOption.preselectedOf(const [socio, autorizado]), autorizado);
  });

  test('preselectedOf sin ninguno marcado da el primero', () {
    expect(
      RoleOption.preselectedOf(const [
        socio,
        RoleOption(code: '06', label: 'Autorizado'),
      ]),
      socio,
    );
  });

  test('dos opciones con los mismos datos son iguales', () {
    expect(
      const RoleOption(code: '02', label: 'Socio', summary: 'x'),
      const RoleOption(code: '02', label: 'Socio', summary: 'x'),
    );
  });
}
