import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';

/// Cual declaracion de renta (ISLR) del ejercicio.
enum IslrReturnForm {
  /// La del ejercicio ya terminado.
  definitive('DEFINITIVA', 'Definitiva'),

  /// El adelanto de la renta del ejercicio en curso.
  estimated('ESTIMADA', 'Estimada');

  const IslrReturnForm(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// El texto para el contribuyente.
  final String label;

  /// La forma de [code], o `null` si esta version no la conoce.
  static IslrReturnForm? fromCode(String code) {
    for (final form in values) {
      if (form.code == code) return form;
    }
    return null;
  }
}

/// Una declaracion de renta que el core ofrece al contribuyente: de que
/// ejercicio y de cual forma, y si se puede iniciar. La app no decide nada de
/// eso: lo lee.
class IslrReturnOption {
  /// Crea la opcion.
  const IslrReturnOption({
    required this.year,
    required this.form,
    this.canStart = false,
    this.late = false,
    this.declaration,
    this.reason,
  });

  /// El ejercicio (el año gravable).
  final int year;

  /// Definitiva o estimada.
  final IslrReturnForm form;

  /// Si el core deja iniciarla (o retomarla) ahora.
  final bool canStart;

  /// Si presentarla seria extemporaneo.
  final bool late;

  /// La declaracion ya presentada de este ejercicio, o `null`.
  final VatDeclaration? declaration;

  /// Por que no se puede iniciar (texto del core), si no se puede.
  final String? reason;
}

/// Una casilla de la planilla: su numero, lo que dice y su valor. El core
/// manda cuales se escriben ([editable]) y calcula las demas.
class IslrReturnCasilla {
  /// Crea la casilla.
  const IslrReturnCasilla({
    required this.number,
    required this.label,
    required this.valueCents,
    this.editable = false,
    this.help,
  });

  /// El numero de casilla de la planilla (`101`).
  final String number;

  /// Lo que dice la casilla.
  final String label;

  /// Su valor, en centimos de bolivar.
  final int valueCents;

  /// Si el contribuyente la escribe (si no, la calcula el core).
  final bool editable;

  /// Una ayuda corta bajo el campo, si el core manda alguna.
  final String? help;
}

/// Un apartado de la planilla (`B. Desgravamenes`) y sus casillas, en el
/// orden en que el core las manda.
class IslrReturnSection {
  /// Crea el apartado.
  const IslrReturnSection({
    required this.id,
    required this.title,
    required this.casillas,
  });

  /// El id del apartado.
  final String id;

  /// Su titulo.
  final String title;

  /// Sus casillas.
  final List<IslrReturnCasilla> casillas;
}

/// El borrador de una declaracion de renta, tal como lo calcula el core.
///
/// Cada vez que se guardan las casillas escritas el core devuelve el
/// borrador entero con todo recalculado: la app nunca suma ni aplica tarifas.
class IslrReturnDraft {
  /// Crea el borrador.
  const IslrReturnDraft({
    required this.id,
    required this.year,
    required this.form,
    required this.sections,
    required this.payableCents,
    required this.creditCents,
    this.canRegister = false,
    this.reason,
    this.declaration,
  });

  /// Id del borrador en el core.
  final String id;

  /// El ejercicio.
  final int year;

  /// Definitiva o estimada.
  final IslrReturnForm form;

  /// Los apartados de la planilla.
  final List<IslrReturnSection> sections;

  /// El impuesto a pagar, en centimos.
  final int payableCents;

  /// El credito del ejercicio (si pago de mas), en centimos.
  final int creditCents;

  /// Si el core deja presentarla con estas cifras.
  final bool canRegister;

  /// Por que no se puede presentar (texto del core), si no se puede.
  final String? reason;

  /// La declaracion recien presentada desde este borrador, o `null`.
  final VatDeclaration? declaration;

  /// Las casillas que se escriben, por numero.
  Map<String, IslrReturnCasilla> get editableCasillas => {
    for (final section in sections)
      for (final casilla in section.casillas)
        if (casilla.editable) casilla.number: casilla,
  };

  /// Este mismo borrador, ya presentado como [declaration].
  IslrReturnDraft registeredAs(VatDeclaration declaration) => IslrReturnDraft(
    id: id,
    year: year,
    form: form,
    sections: sections,
    payableCents: payableCents,
    creditCents: creditCents,
    declaration: declaration,
  );
}
