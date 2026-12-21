import 'dart:typed_data';

import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_logo.dart';

/// El logo del contribuyente en el core (`/api/invoicing/customization/logo`,
/// 11/12). El RIF sale del token: cada cuenta ve, cambia y borra el suyo.
///
/// Nunca lanza: todo fallo vuelve como `Error(Failure)`.
abstract interface class InvoiceLogoRepository {
  /// El logo cargado, o `null` si no hay (404 `LOGO_NO_CONFIGURADO`).
  Future<Result<InvoiceLogo?>> logo();

  /// Carga o reemplaza el logo con [bytes] (PNG, JPEG o WebP). Devuelve el
  /// logo tal como quedo, con el tipo que reconocio el core.
  Future<Result<InvoiceLogo>> upload(Uint8List bytes);

  /// Quita el logo; no falla si no habia.
  Future<Result<void>> delete();
}
