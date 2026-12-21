import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/retry_interceptor.dart';

part 'relationships_api.g.dart';

/// Cliente REST de las relaciones entre contribuyentes (`tax-payer`).
///
/// Cada metodo devuelve JSON crudo (`dynamic`): las paginas son genericas y
/// se leen a mano en `ApiRelationshipsSource`; con `Map<String, dynamic>`
/// retrofit_generator 10 emite codigo que no compila. Los `POST` llevan
/// [RetryInterceptor.noRetryFlag]: repetirlos duplicaria o fallaria la
/// transicion. `status` va como un solo query separado por comas.
@RestApi()
abstract class RelationshipsApi {
  /// Crea el cliente sobre [dio].
  factory RelationshipsApi(Dio dio, {String? baseUrl}) = _RelationshipsApi;

  /// Catalogo de cargos (arreglo plano, sin paginar). Sin [purpose], 01 a
  /// 09; con `REQUEST` o `INVITE` (`RolePurpose`), los que se pueden pedir u
  /// ofrecer, con `default` y `summary`.
  @GET('/api/taxpayers/relationships/roles')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> roles({@Query('purpose') String? purpose});

  /// Relaciones vigentes de la persona.
  @GET('/api/taxpayers/relationships/me')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> myRelationships({
    @Query('page') required int page,
    @Query('size') required int size,
  });

  /// Solicitudes de la persona, filtradas por [status] (`A,B`).
  @GET('/api/taxpayers/relationship-requests/me')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> myRequests({
    @Query('page') required int page,
    @Query('size') required int size,
    @Query('status') String? status,
  });

  /// Crea una solicitud: `{companyRif, relationCode}`.
  @POST('/api/taxpayers/relationship-requests/me')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> createRequest(@Body() Map<String, dynamic> body);

  /// La empresa del [rif] antes de pedir un cargo: razon social, relaciones
  /// de la persona con ella y lo pendiente en las dos direcciones. Valida la
  /// empresa como crear la solicitud (409 sin activar, 404 si no es una
  /// persona juridica). El gateway la limita a 120 llamadas.
  @GET('/api/taxpayers/relationship-requests/me/company')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> companyForRequest(@Query('rif') String rif);

  /// Quienes tienen cargo en la empresa.
  @GET('/api/taxpayers/companies/me/relationships')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> companyRelationships({
    @Query('page') required int page,
    @Query('size') required int size,
  });

  /// Bandeja de la empresa, filtrada por [status] (`A,B`).
  @GET('/api/taxpayers/companies/me/relationship-requests')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> companyRequests({
    @Query('page') required int page,
    @Query('size') required int size,
    @Query('status') String? status,
  });

  /// La persona cancela su solicitud [id], si sigue pendiente. Sin cuerpo.
  @POST('/api/taxpayers/relationship-requests/me/{id}/cancel')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> cancelMyRequest(@Path('id') int id);

  /// La persona acepta la invitacion [id]: crea la relacion. Sin cuerpo.
  @POST('/api/taxpayers/relationship-requests/me/{id}/accept')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> acceptInvitation(@Path('id') int id);

  /// La persona rechaza la invitacion [id]. Sin cuerpo: el motivo es
  /// opcional desde `de8f67f87` (2026-12-04) y el diseño no lo pide.
  @POST('/api/taxpayers/relationship-requests/me/{id}/reject')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> rejectInvitation(@Path('id') int id);

  /// La empresa invita a una persona: `{personRif, relationCode}`.
  @POST('/api/taxpayers/companies/me/relationship-requests')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> invite(@Body() Map<String, dynamic> body);

  /// La empresa retira su invitacion [id], si sigue pendiente. Sin cuerpo.
  @POST('/api/taxpayers/companies/me/relationship-requests/{id}/cancel')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> cancelInvitation(@Path('id') int id);

  /// Aprueba la solicitud [id]. Sin cuerpo.
  @POST('/api/taxpayers/companies/me/relationship-requests/{id}/approve')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> approve(@Path('id') int id);

  /// Rechaza la solicitud [id]: `{reason?}`. El motivo es opcional desde
  /// `de8f67f87` (2026-12-04): sin `reason`, o en blanco, queda en nulo.
  @POST('/api/taxpayers/companies/me/relationship-requests/{id}/reject')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> reject(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
  );

  /// Cambia el cargo o la marca de administrador de accesos de la persona
  /// [personRif]: `{relationCode?, accessAdmin?}`. Responde sus relaciones
  /// vigentes con la empresa.
  @PATCH('/api/taxpayers/companies/me/relationships/{personRif}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> changeMember(
    @Path('personRif') String personRif,
    @Body() Map<String, dynamic> body,
  );

  /// Revoca la relacion de la solicitud [id]. Sin cuerpo: el motivo es
  /// opcional desde `de8f67f87` (2026-12-04) y el diseño no lo pide.
  @POST('/api/taxpayers/companies/me/relationship-requests/{id}/revoke')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> revoke(@Path('id') int id);

  /// La persona sale de la empresa [rif] (con o sin guiones): termina todas
  /// sus relaciones vigentes con ella. `{reason?}`, hasta 250 caracteres.
  /// Solo desde la sesion propia: dentro de la empresa responde 403.
  @POST('/api/taxpayers/relationships/me/companies/{rif}/leave')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> leaveCompany(
    @Path('rif') String rif,
    @Body() Map<String, dynamic> body,
  );
}
