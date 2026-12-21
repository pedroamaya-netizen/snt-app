import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';

/// La solicitud del certificado de facturacion que abre el QR de la web.
abstract interface class CertificateRequestRepository {
  /// Lee la solicitud [id] del QR para mostrar a nombre de quien es y si
  /// todavia espera a la app.
  Future<Result<CertificateAppRequest>> fetch(String id);

  /// Pide el certificado de la sesion al core con la cedula, la clave y la
  /// custodia de [application] (el RIF sale del token). Devuelve el
  /// certificado en tramite con el `customerId`. Va sin fe de vida.
  Future<Result<CertificateEnrollment>> apply(
    CertificateApplication application,
  );

  /// Activa el certificado de facturacion electronica de la empresa de la
  /// sesion (cambio de cuenta). La empresa tiene uno solo y lo firma cada
  /// autorizado con su certificado personal: no lleva cedula, clave ni llave
  /// del telefono. El core responde `CERTIFICADO_PERSONAL_REQUERIDO` si la
  /// persona todavia no tiene el suyo activo.
  Future<Result<CertificateEnrollment>> activateCompany();
}
