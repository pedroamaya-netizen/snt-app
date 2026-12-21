import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/invoicing/data/catalog_repository_impl.dart';
import 'package:seniat/features/invoicing/data/fiscal_documents_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/catalog_repository.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';

part 'invoicing_http_provider.g.dart';

/// Cliente HTTP del facturador.
///
/// Desde el 18-nov el core-facturador esta detras del api-gateway de
/// core-backend (`/api/invoicing/**`): la facturacion usa el MISMO cliente
/// autenticado del resto de la app (base `API_BASE_URL` y token de la
/// sesion). El RIF del emisor sale del token, no de la ruta ni del cuerpo.
///
/// Solo en desarrollo se puede apuntar la facturacion a otro servidor (por
/// ejemplo el mock local del prototipo web) con `INVOICING_API_BASE_URL`: ese
/// cliente lleva los mismos interceptors de sesion, y la llave `X-API-Key` del
/// mock solo si hay `INVOICING_API_KEY`. Lo comparten los repositorios del
/// certificado, de documentos, libros y contingencia.
@Riverpod(keepAlive: true)
Dio invoicingDio(Ref ref) {
  const override = AppConfig.invoicingApiBaseUrl;
  if (override.isEmpty) return ref.watch(dioProvider);
  final dio = buildDio(
    tokenStore: ref.watch(tokenStoreProvider),
    sessionController: ref.watch(sessionControllerProvider),
    sessionExpiry: ref.watch(sessionExpiryProvider),
    baseUrl: override,
  );
  if (AppConfig.invoicingApiKey.isNotEmpty) {
    dio.options.headers['X-API-Key'] = AppConfig.invoicingApiKey;
  }
  ref.onDispose(dio.close);
  return dio;
}

/// Repositorio de los documentos fiscales y del modulo de facturacion.
@Riverpod(keepAlive: true)
FiscalDocumentsRepository fiscalDocumentsRepository(Ref ref) =>
    FiscalDocumentsRepositoryImpl(ref.watch(invoicingDioProvider));

/// Repositorio de Mi catalogo.
@Riverpod(keepAlive: true)
CatalogRepository catalogRepository(Ref ref) =>
    CatalogRepositoryImpl(ref.watch(invoicingDioProvider));
