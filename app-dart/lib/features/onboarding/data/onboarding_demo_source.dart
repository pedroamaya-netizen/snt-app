import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';

/// Datos de demostracion del flujo de activacion.
///
/// **Este es el unico archivo del proyecto con datos inventados**, y es a
/// proposito: cuando exista el backend, se reemplaza por un repositorio y
/// ninguna pantalla se entera, porque todas reciben estos valores por el
/// notifier y no los conocen de primera mano.
///
/// Nada de lo que hay aca es un secreto ni un dato real: son los mismos valores
/// que muestran las maquetas.
abstract final class OnboardingDemoSource {
  /// Usuario que el diseno usa en todas las pantallas.
  static const demoUsername = 'MSALAS-DEMO';

  /// Codigo que las maquetas piden escribir para avanzar.
  static const demoOtp = '123456';

  /// Identidad asociada a la cuenta de demo.
  static const identity = IdentitySummary(
    fullName: 'Mariana Salas',
    username: demoUsername,
    nationality: 'Venezolana',
    maskedIdNumber: 'V-00.•••.001',
    fullIdNumber: 'V-00.000.001',
    source: 'SENIAT',
    accountStatus: 'Activa',
  );

  /// Correo de la maqueta. Ya no se precarga en el campo.
  static const suggestedEmail = 'mariana.salas@ejemplo.test';

  /// Codigo del comprobante QR de la pantalla de revision.
  static const addressQrCode = 'DOM-98896481';

  // ---------------------------------------------------------------------------
  // Camino "soy nuevo, no tengo cuenta SENIAT"
  // ---------------------------------------------------------------------------

  /// Nombre provisorio de "soy nuevo" hasta que se confirman sus datos.
  ///
  /// La cedula no trae el nombre: llega con SAIME o con "Confirma tus datos".
  /// Mientras tanto las pantallas compartidas necesitan a quien nombrar.
  static const newUserFullName = 'Mariana Salas';
}
