import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/address_type_names.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

/// Formateo de los datos del padron, compartido por Inicio, Perfil y RIF.
///
/// Vive en `core` porque las tres features lo necesitan igual, y tres copias
/// de "como se escribe un RIF" terminan discrepando. Las features mapean a sus
/// entities en su propio `data/`, pero con estas piezas.
///
/// Los textos quedan en la caja del backend (mayusculas), como en los
/// documentos del SENIAT: pasar "EXICOL C.A" a formato titulo rompe siglas. La
/// unica excepcion es [givenName], que es un saludo.
abstract final class TaxpayerFormat {
  /// Dato que el contrato modela pero no vino para este contribuyente.
  static const notRegistered = 'No registrado';

  /// Fecha que el contrato modela pero no vino o no se pudo leer.
  static const notRegisteredDate = 'No registrada';

  /// Valores con los que el padron dice "no hay dato".
  static const _sentinels = {'NO APLICA', 'NO INDICA', 'NULL'};

  static final _spaces = RegExp(r'\s+');
  static final _digits = RegExp(r'^\d+$');

  static const _monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  /// Recorta, colapsa espacios repetidos, y devuelve `null` si queda vacio o
  /// es un centinela del padron.
  static String? clean(String? value) {
    if (value == null) return null;
    final text = value.trim().replaceAll(_spaces, ' ');
    if (text.isEmpty || _sentinels.contains(text.toUpperCase())) return null;
    return text;
  }

  /// RIF formateado, o [notRegistered].
  static String rif(String? raw) {
    final value = clean(raw);
    return value == null ? notRegistered : formatRif(value);
  }

  /// Cedula con la letra del RIF y puntos de miles (`V-17.855.550`).
  ///
  /// La letra sale del RIF porque la cedula viaja sin ella. Si la cedula no son
  /// solo digitos, se devuelve tal cual.
  static String? nationalId(String? id, {required String? rif}) {
    final digits = clean(id);
    if (digits == null) return null;
    if (!_digits.hasMatch(digits)) return digits;

    final letter = clean(rif)?.substring(0, 1).toUpperCase() ?? 'V';
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
      grouped.write(digits[i]);
    }
    return '$letter-$grouped';
  }

  /// Cedula con la letra del RIF, sin guion ni puntos (`V26848692`): asi la
  /// muestra «Datos personales y RIF».
  ///
  /// Si la cedula no son solo digitos, se devuelve tal cual.
  static String? compactNationalId(String? id, {required String? rif}) {
    final digits = clean(id);
    if (digits == null) return null;
    if (!_digits.hasMatch(digits)) return digits;

    final letter = clean(rif)?.substring(0, 1).toUpperCase() ?? 'V';
    return '$letter$digits';
  }

  /// Fecha ISO-8601 (`2027-03-16`) como `16/03/2027`, o `null` si no parsea.
  static String? date(String? iso) {
    final value = clean(iso);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;

    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year}';
  }

  /// Cierre fiscal ISO-8601 (`2024-12-31`) como `31/Diciembre`, que es como
  /// lo escribe el comprobante de RIF: el año del dato no significa nada, el
  /// ejercicio cierra ese dia todos los años. `null` si no parsea.
  static String? fiscalYearEnd(String? iso) {
    final value = clean(iso);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    final day = parsed.day.toString().padLeft(2, '0');
    return '$day/${_monthNames[parsed.month - 1]}';
  }

  /// Actividad economica como `4719 — DESCRIPCION`. Con una sola de las dos
  /// partes, esa sola; sin ninguna, `null`.
  static String? economicActivity(String? code, String? description) {
    final parts = [clean(code), clean(description)].nonNulls;
    return parts.isEmpty ? null : parts.join(' — ');
  }

  /// Nombre para mostrar.
  ///
  /// En una persona juridica el backend manda la razon social en `lastName` y
  /// nada en `firstName`, asi que la misma regla sirve para las dos. Sin
  /// ninguno de los dos, el RIF formateado.
  static String name(TaxpayerProfileDto dto) {
    final parts = [clean(dto.firstName), clean(dto.lastName)].nonNulls;
    return parts.isEmpty ? rif(dto.rif) : parts.join(' ');
  }

  /// Direccion corta para una fila de menu, toda en mayusculas:
  /// `CARACAS, MUNICIPIO LIBERTADOR`.
  ///
  /// Sin ciudad ni municipio, el estado. Sin nada, `null`.
  static String? shortAddress(FiscalAddressDto? address) {
    if (address == null) return null;
    final city = clean(address.city?.description);
    final municipality = clean(address.municipality?.description);
    final parts = [
      city,
      if (municipality != null) 'Municipio $municipality',
    ].nonNulls;
    final short = parts.isNotEmpty
        ? parts.join(', ')
        : clean(address.state?.description);
    return short?.toUpperCase();
  }

  /// Domicilio como lo imprime el comprobante de RIF de la web: sector; via
  /// y edificacion en un solo tramo; local; parroquia, municipio, ciudad y
  /// estado; todo en mayusculas. Sin nada, `null`.
  ///
  /// Cada parte de sector, via, edificacion y local lleva delante el nombre
  /// de su tipo ("URBANIZACION TRIGAL", "AVENIDA AV EL PLACER") si [types]
  /// lo tiene y el nombre no empieza ya con el: "Oficina mia", de tipo
  /// OFICINA, queda "OFICINA MIA" y no "OFICINA OFICINA MIA". Un tipo sin
  /// nombre no se imprime, ni el local que no aplica.
  ///
  /// Es la regla del comprobante de la web desde el 2026-11-17. La usan el
  /// PDF y la pantalla del comprobante.
  static String? printedAddress(
    FiscalAddressDto? address, {
    AddressTypeNames types = AddressTypeNames.none,
  }) {
    if (address == null) return null;
    String? typed(CodeDescriptionDto? part, Map<String, String> names) {
      final name = clean(part?.description);
      if (name == null) return null;
      final type = clean(names[part?.code?.trim()]);
      if (type == null || name.toUpperCase().startsWith(type.toUpperCase())) {
        return name;
      }
      return '$type $name';
    }

    final street = [
      typed(address.roadType, types.road),
      typed(address.buildingType, types.building),
    ].nonNulls.join(' ');
    final premisesCode = address.premisesType?.code?.trim();
    final parts = [
      typed(address.sectorType, types.sector),
      if (street.isNotEmpty) street,
      if (premisesCode != CatalogOption.premisesNotApplicable.code)
        typed(address.premisesType, types.premises),
      clean(address.parish?.description),
      clean(address.municipality?.description),
      clean(address.city?.description),
      clean(address.state?.description),
    ].nonNulls;
    return parts.isEmpty ? null : parts.join(', ').toUpperCase();
  }

  static final _ordinaryTaxpayer = RegExp(
    r'\bcontribuyente\s+ordinario\b',
    caseSensitive: false,
  );
  static final _ordinaryOnly = RegExp(
    r'^\s*ordinario\s*$',
    caseSensitive: false,
  );

  /// El tipo o la condicion de contribuyente con la palabra de la web:
  /// "Contribuyente Ordinario del IVA" pasa a "Contribuyente No Especial del
  /// IVA", y "ORDINARIO" a "NO ESPECIAL", respetando la caja. Lo demas
  /// queda igual.
  ///
  /// El padron dice "ordinario"; la web lo cambia al mostrarlo y al imprimir
  /// el comprobante, y la app tiene que decir lo mismo.
  static String? nonSpecial(String? value) {
    if (value == null || value.isEmpty) return value;
    final replaced = value.replaceAllMapped(
      _ordinaryTaxpayer,
      (match) => match[0] == match[0]!.toUpperCase()
          ? 'CONTRIBUYENTE NO ESPECIAL'
          : 'Contribuyente No Especial',
    );
    if (replaced != value) return replaced;
    if (!_ordinaryOnly.hasMatch(value)) return value;
    return value == value.toUpperCase() ? 'NO ESPECIAL' : 'No Especial';
  }

  /// Primer nombre con mayuscula inicial, para el saludo del Inicio.
  ///
  /// "VÍCTOR JOSÉ" -> "Víctor". Es la unica pieza que no respeta la caja del
  /// backend: "Hola, VÍCTOR" se lee como un grito.
  static String? givenName(String? firstName) {
    final value = clean(firstName);
    if (value == null) return null;
    final first = value.split(' ').first;
    return first[0].toUpperCase() + first.substring(1).toLowerCase();
  }
}
