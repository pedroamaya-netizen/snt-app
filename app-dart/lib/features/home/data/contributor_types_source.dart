import 'package:seniat/features/home/data/contributor_types_api.dart';

/// Descripcion de un tipo de contribuyente, para el rotulo del Inicio.
///
/// **Nunca decide que Inicio se muestra**: eso lo decide el codigo del token.
/// Por eso nunca lanza ni bloquea; si no hay descripcion, el llamador usa un
/// texto fijo.
// La interfaz de un metodo es intencional: permite cambiar el catalogo real por
// el fake de `USE_FAKE_AUTH` y por mocks en los tests del repositorio.
// ignore: one_member_abstracts
abstract interface class ContributorTypesSource {
  /// Descripcion del [code], o `null` si no se pudo obtener.
  Future<String?> descriptionFor(String code);
}

/// Implementacion real. Guarda la tabla la primera vez que la obtiene.
class ApiContributorTypesSource implements ContributorTypesSource {
  /// Crea la fuente.
  ApiContributorTypesSource(this._api);

  final ContributorTypesApi _api;
  Map<String, String>? _table;

  @override
  Future<String?> descriptionFor(String code) async {
    try {
      final table = _table ??= {
        for (final row in await _api.contributorTypes())
          if ((row.codigoTipoContribuyente, row.descripcionTipoContribuyente)
              case (final c?, final d?))
            c.trim(): d.trim(),
      };
      return table[code];
    } on Object {
      // El catalogo es decorativo: un fallo aca no puede tumbar el Inicio.
      // No se guarda nada, asi la proxima carga lo vuelve a intentar.
      return null;
    }
  }
}

/// Implementacion en memoria para `USE_FAKE_AUTH`, con la tabla de dev.
class FakeContributorTypesSource implements ContributorTypesSource {
  /// Crea el fake.
  const FakeContributorTypesSource();

  static const _table = {
    '00': 'CONTRIBUYENTE ORDINARIO',
    '10': 'CONTRIBUYENTE ESPECIAL',
    '11': 'CONTRIBUYENTE DE RÉGIMEN SIMPLIFICADO',
    '12': 'CONTRIBUYENTES ESPECIALES/ORDINARIOS',
  };

  @override
  Future<String?> descriptionFor(String code) async => _table[code];
}
