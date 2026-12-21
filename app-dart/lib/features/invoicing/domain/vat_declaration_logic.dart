import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';

/// El texto que firma el telefono al presentar la declaracion de IVA, tal
/// cual lo arma el core (UTF-8, sin salto final):
///
/// ```text
/// DECLARACION_IVA
/// forma=99030
/// periodo=<AAAAMM>
/// monto=<total a pagar en centimos>
/// sustitutiva=<true|false>
/// llave=<Idempotency-Key>
/// ```
///
/// Lleva el monto: lo que se firma es lo que se ve en pantalla, y si los
/// libros cambiaron, el core rechaza la firma en vez de presentar otra
/// cifra. Lleva la llave: una firma capturada no sirve para otra
/// presentacion.
String vatDeclarationSigningIntent({
  required String period,
  required int amountCents,
  required bool substitute,
  required String idempotencyKey,
}) => [
  'DECLARACION_IVA',
  'forma=99030',
  'periodo=$period',
  'monto=$amountCents',
  'sustitutiva=$substitute',
  'llave=$idempotencyKey',
].join('\n');

/// El texto para el contribuyente de un fallo al presentar. Los codigos los
/// decide el core; los que no se conocen salen con su propio texto.
String vatDeclarationFailureMessage(Failure failure) => switch (failure.code) {
  'PERIODO_NO_TERMINADO' =>
    'El mes todavía no termina: la declaración se presenta cuando '
        'cierra.',
  'MONTO_DESACTUALIZADO' =>
    'Tus libros cambiaron mientras revisabas. Vuelve a abrir la '
        'planilla y revisa el total.',
  'DECLARACION_YA_PRESENTADA' =>
    'Este mes ya tiene una declaración presentada.',
  'CERTIFICADO_REQUERIDO' =>
    'Necesitas tu certificado de facturación activo para firmar la '
        'declaración.',
  _ => failure.message,
};

/// El texto que firma el telefono al presentar la forma 35 (retenciones de
/// IVA) de una quincena, tal cual lo arma el core (UTF-8, sin salto final):
///
/// ```text
/// DECLARACION_RETENCIONES
/// forma=35
/// periodo=<AAAAMM>
/// quincena=<1|2>
/// comprobantes=<cuantos>
/// monto=<retenido en centimos>
/// sustitutiva=<true|false>
/// llave=<Idempotency-Key>
/// ```
///
/// Lleva cuantos comprobantes y cuanto retenido: lo firmado es lo que se ve,
/// y si el agente emitio otro comprobante mientras revisaba, el core rechaza.
String withholdingDeclarationSigningIntent({
  required String period,
  required Fortnight fortnight,
  required int voucherCount,
  required int withheldCents,
  required bool substitute,
  required String idempotencyKey,
}) => [
  'DECLARACION_RETENCIONES',
  'forma=35',
  'periodo=$period',
  'quincena=${fortnight.value}',
  'comprobantes=$voucherCount',
  'monto=$withheldCents',
  'sustitutiva=$substitute',
  'llave=$idempotencyKey',
].join('\n');

/// El texto para el agente de un fallo al presentar la forma 35. Los codigos
/// los decide el core; los que no son de la forma 35 salen como en
/// [vatDeclarationFailureMessage].
String withholdingDeclarationFailureMessage(Failure failure) =>
    switch (failure.code) {
      'QUINCENA_NO_TERMINADA' =>
        'La quincena todavía no termina: la forma 35 se presenta cuando '
            'cierra.',
      'SIN_COMPROBANTES' =>
        'No hay comprobantes de retención en esta quincena.',
      'MONTO_DESACTUALIZADO' =>
        'Emitiste o cambiaste comprobantes mientras revisabas. Vuelve a '
            'abrir la quincena y revisa el total.',
      'DECLARACION_YA_PRESENTADA' =>
        'Esta quincena ya tiene una forma 35 presentada.',
      _ => vatDeclarationFailureMessage(failure),
    };

/// El texto que firma el telefono al presentar la forma 99021 (IGTF) de una
/// quincena, tal cual lo arma el core (UTF-8, sin salto final):
///
/// ```text
/// DECLARACION_IGTF
/// forma=99021
/// periodo=<AAAAMM>
/// quincena=<1|2>
/// operaciones=<cuantas>
/// impuesto=<a pagar en centimos>
/// complementaria=<true|false>
/// llave=<Idempotency-Key>
/// ```
///
/// Lleva las operaciones y el impuesto: lo firmado es lo que se ve, y si se
/// emitio otra factura mientras se revisaba, el core rechaza.
String igtfDeclarationSigningIntent({
  required String period,
  required Fortnight fortnight,
  required int operations,
  required int taxCents,
  required bool supplement,
  required String idempotencyKey,
}) => [
  'DECLARACION_IGTF',
  'forma=99021',
  'periodo=$period',
  'quincena=${fortnight.value}',
  'operaciones=$operations',
  'impuesto=$taxCents',
  'complementaria=$supplement',
  'llave=$idempotencyKey',
].join('\n');

/// El texto para el contribuyente de un fallo al presentar la forma 99021.
/// Los codigos los decide el core; los que no son del IGTF salen como en
/// [vatDeclarationFailureMessage].
String igtfDeclarationFailureMessage(Failure failure) => switch (failure.code) {
  'QUINCENA_NO_TERMINADA' =>
    'La quincena todavía no termina: el IGTF se declara cuando cierra.',
  'SIN_OPERACIONES' => 'No hay operaciones con IGTF en esta quincena.',
  'MONTO_DESACTUALIZADO' =>
    'Emitiste o cambiaste facturas mientras revisabas. Vuelve a abrir '
        'la quincena y revisa el impuesto.',
  'DECLARACION_YA_PRESENTADA' =>
    'Esta quincena ya tiene una declaración del IGTF presentada.',
  _ => vatDeclarationFailureMessage(failure),
};

/// El texto que firma el telefono al presentar el aporte DPP (forma 99019),
/// tal cual lo arma el core (UTF-8, sin salto final):
///
/// ```text
/// DECLARACION_DPP
/// forma=99019
/// periodo=<AAAAMM>
/// empleados=<cuantos>
/// sueldos=<declarados en centimos, o vacio>
/// impuesto=<a pagar en centimos>
/// llave=<Idempotency-Key>
/// ```
///
/// Lleva el impuesto: lo firmado es lo que se vio; si el calculo del core
/// cambio (la tasa, por ejemplo), el core rechaza.
String dppDeclarationSigningIntent({
  required String period,
  required int employees,
  required int? declaredSalariesCents,
  required int taxCents,
  required String idempotencyKey,
}) => [
  'DECLARACION_DPP',
  'forma=99019',
  'periodo=$period',
  'empleados=$employees',
  'sueldos=${declaredSalariesCents ?? ''}',
  'impuesto=$taxCents',
  'llave=$idempotencyKey',
].join('\n');

/// El texto para el contribuyente de un fallo al presentar el aporte DPP.
/// Los codigos que no son del DPP salen como en
/// [vatDeclarationFailureMessage].
String dppDeclarationFailureMessage(Failure failure) => switch (failure.code) {
  'MES_NO_TERMINADO' =>
    'El mes todavía no termina: el aporte se declara cuando cierra.',
  'IMPUESTO_MENOR_AL_MINIMO' =>
    'El monto a pagar debe ser al menos Bs. 1 para registrar la declaración.',
  'MONTO_DESACTUALIZADO' =>
    'El cálculo cambió (por ejemplo, la tasa del día). Vuelve a calcular y '
        'revisa el aporte.',
  'DECLARACION_YA_PRESENTADA' => 'Ese mes ya tiene la declaración presentada.',
  _ => vatDeclarationFailureMessage(failure),
};

/// Los meses que ofrece la pantalla del aporte DPP: los [count] anteriores
/// al mes de [now], del mas reciente al mas antiguo (`AAAAMM`). Solo es la
/// lista que se ve: si un mes se puede declarar lo dice el core.
List<String> dppPeriods(DateTime now, {int count = 6}) => [
  for (var back = 1; back <= count; back++)
    () {
      final month = DateTime(now.year, now.month - back);
      return '${month.year}${month.month.toString().padLeft(2, '0')}';
    }(),
];

/// El texto que firma el telefono al presentar la renta (ISLR), tal cual lo
/// arma el core (UTF-8, sin salto final):
///
/// ```text
/// DECLARACION_ISLR
/// forma=<DEFINITIVA|ESTIMADA>
/// ejercicio=<año>
/// declaracion=<id del borrador>
/// total=<a pagar en centimos>
/// llave=<Idempotency-Key>
/// ```
///
/// Lleva el total: lo firmado es lo que se vio; si las cifras cambiaron en
/// el core, este rechaza.
String islrReturnSigningIntent({
  required IslrReturnForm form,
  required int year,
  required String draftId,
  required int totalCents,
  required String idempotencyKey,
}) => [
  'DECLARACION_ISLR',
  'forma=${form.code}',
  'ejercicio=$year',
  'declaracion=$draftId',
  'total=$totalCents',
  'llave=$idempotencyKey',
].join('\n');

/// El texto para el contribuyente de un fallo con la declaracion de renta.
/// Los codigos que no son de la renta salen como en
/// [vatDeclarationFailureMessage].
String islrReturnFailureMessage(Failure failure) => switch (failure.code) {
  'EJERCICIO_NO_DECLARABLE' => 'Ese ejercicio todavía no se puede declarar.',
  'DECLARACION_INCOMPLETA' =>
    'Faltan datos en la declaración. Revisa las casillas y calcula de nuevo.',
  'MONTO_DESACTUALIZADO' =>
    'Las cifras cambiaron. Calcula de nuevo y revisa el impuesto.',
  'DECLARACION_YA_PRESENTADA' =>
    'Ese ejercicio ya tiene la declaración presentada.',
  _ => vatDeclarationFailureMessage(failure),
};
