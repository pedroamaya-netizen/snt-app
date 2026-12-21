/// Numero de caso simulado de todo reporte (anexo C de la spec).
const demoReportCase = 'SNT-2026-004512';

/// Que se reporta: cada origen trae su titulo y sus motivos, como el
/// `irReporte` del prototipo v3.
///
/// Es un enum y no un par de parametros en la ruta: asi la URL sobrevive a un
/// enlace directo y el texto no viaja por ella.
enum ReportKind {
  /// Desde Perfil y Ayuda y soporte.
  problem('Reportar un problema', [
    'La app no carga',
    'Un dato no es correcto',
    'No puedo completar un trámite',
    'Otro motivo',
  ]),

  /// Desde la confirmacion de identidad, si los datos no le corresponden.
  discrepancy('Reportar discrepancia', [
    'Mi nombre no es correcto',
    'Mi cédula no es correcta',
    'Mi fecha de nacimiento no es correcta',
    'Otro dato',
  ]),

  /// Desde "No pudimos validarle", al recuperar los datos.
  claim('Generar un reclamo', [
    'No pude validar mi rostro',
    'El SAIME no responde',
    'Mis datos del SAIME no son correctos',
    'Otro motivo',
  ]),

  /// Desde una firma pendiente de la empresa.
  correction('Solicitar corrección', [
    'Monto incorrecto',
    'Falta un soporte',
    'Período equivocado',
    'Otro motivo',
  ]);

  const ReportKind(this.title, this.reasons);

  /// Titulo de la pantalla.
  final String title;

  /// Motivos que se ofrecen.
  final List<String> reasons;
}
