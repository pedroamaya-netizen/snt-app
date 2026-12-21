import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'tax_account_api.g.dart';

/// Cliente REST de `tax-account-service`.
///
/// Declara solo las consultas que la app usa, y siempre **sin
/// identificador**: el contribuyente sale del token. Pasar `idContribuyente` o
/// `rif` de otro contribuyente responde 403 si no se es funcionario; y
/// `/api/compromisos` no tiene parametro `rif`, asi que uno agregado se
/// ignoraria en silencio y devolveria la deuda de quien inicio sesion. Ver
/// `docs/backend-api.md`.
///
/// Devuelven el JSON crudo (`dynamic`) porque la pagina es generica y se
/// escribe a mano (`TaxAccountPageDto`); la lectura la hace
/// `ApiTaxAccountSource`. No se declara `Map<String, dynamic>`: con ese tipo
/// retrofit_generator 10 emite `dynamic.fromJson(...)`, que no compila, y
/// como los `.g.dart` estan fuera del analisis el error recien aparece al
/// correr los tests.
///
/// `Accept-Language` va explicito para que los mensajes de error lleguen en
/// español aunque el servidor cambie su idioma por defecto.
@RestApi()
abstract class TaxAccountApi {
  /// Crea el cliente sobre [dio].
  factory TaxAccountApi(Dio dio, {String? baseUrl}) = _TaxAccountApi;

  /// Compromisos de pago vivos (`origen=PENDIENTES`, el default).
  @GET('/api/compromisos')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> commitments({
    @Query('page') required int page,
    @Query('size') required int size,
  });

  /// Calendario de obligaciones hasta dentro de 12 meses. El contribuyente
  /// sale del token.
  ///
  /// [from] (`desde`, ISO `yyyy-MM-dd`, de hoy a 24 meses atras) incluye lo
  /// ya vencido de IVA e ISLR; `null` empieza hoy.
  @GET('/api/obligaciones/calendario')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> obligationCalendar({@Query('desde') String? from});

  /// Cartelera del contribuyente: lo que vence o vencio en 30 dias y lo
  /// pagado en los ultimos 30. Sin parametros: el contribuyente sale del
  /// token. La respuesta lleva `Cache-Control: no-store`.
  @GET('/api/obligaciones/cartelera')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> billboard();

  /// Movimientos de la cuenta entre [from] y [to], ISO `yyyy-MM-dd`.
  @GET('/api/estado-cuenta/transacciones')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> transactions({
    @Query('fechaDesde') required String from,
    @Query('fechaHasta') required String to,
    @Query('page') required int page,
    @Query('size') required int size,
  });

  /// Catalogo de impuestos del portal: una lista de `{codigo, descripcion}`,
  /// sin paginar.
  @GET('/api/catalogos/impuestos')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> taxCatalog();

  /// La planilla del compromiso [commitmentId] y los bancos donde pagarla
  /// por internet (T6). 404 `PAYMENT_COMMITMENT_SLIP_NOT_FOUND` si no existe
  /// o es de otro contribuyente.
  @GET('/api/compromisos/pago-electronico')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> electronicPayment({
    @Query('idCompromiso') required int commitmentId,
  });

  /// Pagos sin conciliar entre [from] y [to], ISO `yyyy-MM-dd`.
  @GET('/api/estado-cuenta/no-conciliados')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> unreconciled({
    @Query('fechaDesde') required String from,
    @Query('fechaHasta') required String to,
    @Query('page') required int page,
    @Query('size') required int size,
  });
}
