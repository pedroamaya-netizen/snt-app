import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/data/dtos/saime_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

/// El bloque biografico tal como lo documenta SAIME, fecha imposible incluida.
const _documented = <String, dynamic>{
  'firstName': 'Pedro',
  'secondName': 'Jose',
  'firstSurname': 'Castillo',
  'secondSurname': 'Rojas',
  'gender': 'Male',
  'identificationType': 'Venezolano cedulado',
  'birthDate': '1980-02-30',
  'civilState': 'Married',
  'objection': 'Cédula sin problemas',
  'identificationClasification': 'Ciudadano Venezolano',
};

/// Transaccion cerrada y verificada con [biographicData].
Map<String, dynamic> _verified(Object? biographicData) => {
  'code': '99xx3e3b-8e88-4072-a39a-ef6c97f08fa9',
  'identificationCode': 'CI',
  'identificationSerial': 'V-12345678',
  'attempts': 1,
  'status': 'Closed',
  'result': 'Verified',
  'biographicData': biographicData,
  'biographicDataResult': 'Success',
};

SaimeIdentity? _identityOf(Map<String, dynamic> json) =>
    SaimeTransactionDto.fromJson(json).toEntity().identity;

void main() {
  test('lee la identidad documentada por SAIME', () {
    final identity = _identityOf(_verified(_documented));

    expect(
      identity,
      const SaimeIdentity(
        givenNames: 'PEDRO JOSE',
        surnames: 'CASTILLO ROJAS',
        sex: Sex.male,
        maritalStatusCode: '2',
      ),
    );
    expect(
      identity?.birthDate,
      isNull,
      reason: '1980-02-30 no existe: no se convierte en el 1 de marzo',
    );
  });

  test('una fecha valida se lee sin hora', () {
    final identity = _identityOf(
      _verified({..._documented, 'birthDate': '1985-02-20'}),
    );

    expect(identity?.birthDate, DateTime(1985, 2, 20));
  });

  test('sin biographicData la verificacion sigue aprobada', () {
    final json = _verified(null)..remove('biographicData');
    final verification = SaimeTransactionDto.fromJson(json).toEntity();

    expect(verification.isApproved, isTrue);
    expect(verification.identity, isNull);
  });

  test('"None" en lugar del bloque no rompe nada', () {
    expect(_identityOf(_verified('None')), isNull);
  });

  test('lo que no se entiende queda vacio y lo demas se conserva', () {
    final identity = _identityOf(
      _verified({
        ..._documented,
        'gender': 'Other',
        'civilState': 'Complicated',
        'birthDate': '20/02/1985',
        'secondName': 12,
      }),
    );

    expect(identity?.givenNames, 'PEDRO');
    expect(identity?.surnames, 'CASTILLO ROJAS');
    expect(identity?.sex, isNull);
    expect(identity?.maritalStatusCode, isNull);
    expect(identity?.birthDate, isNull);
  });

  test('un bloque sin nada utilizable da null', () {
    expect(_identityOf(_verified({'firstName': ' ', 'gender': 'X'})), isNull);
  });

  test('traduce los cuatro estados civiles de SAIME', () {
    String? codeOf(String civilState) => _identityOf(
      _verified({..._documented, 'civilState': civilState}),
    )?.maritalStatusCode;

    expect(codeOf('Single'), '1');
    expect(codeOf('Married'), '2');
    expect(codeOf('Widowed'), '3');
    expect(codeOf('Divorced'), '4');
  });

  test('los marcadores de vacio no se cuelan en el nombre', () {
    final identity = _identityOf(
      _verified({
        ..._documented,
        'secondName': 'None',
        'secondSurname': ' null ',
        'gender': 'N/A',
        'civilState': '-',
      }),
    );

    expect(identity?.givenNames, 'PEDRO');
    expect(identity?.surnames, 'CASTILLO');
    expect(identity?.sex, isNull);
    expect(identity?.maritalStatusCode, isNull);
  });
}
