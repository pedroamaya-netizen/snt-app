import 'package:flutter/foundation.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';

/// Quien activa su cuenta personal entrando por una empresa (casos 2222 y
/// 4444 de SeniatApp 2, `rd.modo = empresa`).
///
/// La cedula ya la escribio en «Identifica quién ingresa», asi que el
/// recorrido no la pide ni la escanea: arranca en «Su cédula asociada a la
/// cuenta», con el nombre y el usuario enmascarados.
@immutable
class RecoveryForCompany {
  /// Crea el modo empresa.
  const RecoveryForCompany({
    required this.holderName,
    required this.rif,
    required this.linked,
    this.simulatedPerson,
  });

  /// Nombre de quien entra, para mostrarlo enmascarado.
  final String holderName;

  /// Su RIF personal sin separadores, para mostrarlo enmascarado.
  final String rif;

  /// `true` si ya esta vinculada a la empresa: al terminar entra a ella. Si
  /// no, sigue con su solicitud de acceso.
  final bool linked;

  /// La persona de una cedula de prueba. Con ella el rostro no va al SAIME
  /// y sus datos son los de la demo: una cedula de prueba nunca llega al
  /// backend.
  final RecoveredPerson? simulatedPerson;

  @override
  bool operator ==(Object other) =>
      other is RecoveryForCompany &&
      other.holderName == holderName &&
      other.rif == rif &&
      other.linked == linked &&
      other.simulatedPerson == simulatedPerson;

  @override
  int get hashCode => Object.hash(holderName, rif, linked, simulatedPerson);
}

/// Quien inicio sesion con el onboarding pendiente (`onboarding: false`).
///
/// Recorre la reactivacion (decision de Ezequiel, 2026-11-11: "van de la
/// mano, ambos significan lo mismo"), pero la cedula sale de su cuenta y no
/// se escanea: «Su cédula asociada a la cuenta» la muestra fija y pide solo
/// el captcha, que abrir el proceso todavia exige. Al terminar sigue con la
/// sesion abierta.
@immutable
class RecoveryForPending {
  /// Crea el modo pendiente.
  const RecoveryForPending({required this.holderName, required this.username});

  /// Nombre del padron, para la tarjeta de la cedula.
  final String holderName;

  /// Usuario con el que inicio sesion.
  final String username;

  @override
  bool operator ==(Object other) =>
      other is RecoveryForPending &&
      other.holderName == holderName &&
      other.username == username;

  @override
  int get hashCode => Object.hash(holderName, username);
}

/// Lo que "Recuperar mis datos" ya sabe.
///
/// Escrito a mano, con un [copyWith] que no sirve para volver un campo a
/// `null`: eso se hace empezando de nuevo.
@immutable
class AccountRecoveryState {
  /// Crea el estado. Sin argumentos es un recorrido que no empezo.
  const AccountRecoveryState({
    this.reactivating = false,
    this.company,
    this.pending,
    this.letter = 'V',
    this.number = '',
    this.person,
    this.verified = const {},
    this.changed = const {},
    this.pendingDestination,
    this.address = const FiscalAddress(),
    this.prefillingAddress = false,
    this.companySessionToken,
  });

  /// `true` si entro por "Ya tenía usuario del SENIAT": el mismo recorrido
  /// reactiva la cuenta, con otros textos y otra salida.
  final bool reactivating;

  /// Modo empresa, o `null` en la recuperacion y la reactivacion.
  final RecoveryForCompany? company;

  /// Onboarding pendiente con la sesion abierta, o `null`. Va siempre con
  /// [reactivating]: es el mismo proceso.
  final RecoveryForPending? pending;

  /// Letra de la cedula.
  final String letter;

  /// Numero de la cedula, solo digitos.
  final String number;

  /// La persona, despues del rostro.
  final RecoveredPerson? person;

  /// Contactos confirmados con su codigo.
  final Set<RecoveryChannel> verified;

  /// Contactos que la persona cambio.
  final Set<RecoveryChannel> changed;

  /// Dato nuevo al que se mando el ultimo codigo.
  final String? pendingDestination;

  /// Domicilio escrito.
  final FiscalAddress address;

  /// `true` mientras se precarga el domicilio del proceso: la ruta del
  /// domicilio muestra un cargador en vez del formulario.
  final bool prefillingAddress;

  /// `legalSessionToken` de la empresa desde cuyo acceso se abrio el
  /// recorrido, o `null`. Con el, el proceso se abre sin captcha (backend
  /// `fde0049d`). Se descarta si el servidor ya no lo acepta, y desde ahi se
  /// sigue con el captcha. No se imprime: autoriza a abrir procesos.
  final String? companySessionToken;

  /// Cedula como la pide el servidor: `V-12345678`.
  String get serial => '$letter-$number';

  /// Primer contacto sin confirmar, o `null` si ya estan los dos.
  RecoveryChannel? get nextChannel {
    for (final channel in RecoveryChannel.values) {
      if (!verified.contains(channel)) return channel;
    }
    return null;
  }

  /// Copia con los campos indicados.
  AccountRecoveryState copyWith({
    String? letter,
    String? number,
    RecoveredPerson? person,
    Set<RecoveryChannel>? verified,
    Set<RecoveryChannel>? changed,
    String? pendingDestination,
    FiscalAddress? address,
    bool? prefillingAddress,
  }) => AccountRecoveryState(
    companySessionToken: companySessionToken,
    reactivating: reactivating,
    company: company,
    pending: pending,
    letter: letter ?? this.letter,
    number: number ?? this.number,
    person: person ?? this.person,
    verified: verified ?? this.verified,
    changed: changed ?? this.changed,
    pendingDestination: pendingDestination ?? this.pendingDestination,
    address: address ?? this.address,
    prefillingAddress: prefillingAddress ?? this.prefillingAddress,
  );

  /// Esta misma, sin [companySessionToken]: el servidor ya no lo acepta.
  AccountRecoveryState withoutCompanySession() => AccountRecoveryState(
    reactivating: reactivating,
    company: company,
    pending: pending,
    letter: letter,
    number: number,
    person: person,
    verified: verified,
    changed: changed,
    pendingDestination: pendingDestination,
    address: address,
    prefillingAddress: prefillingAddress,
  );

  @override
  bool operator ==(Object other) =>
      other is AccountRecoveryState &&
      other.companySessionToken == companySessionToken &&
      other.reactivating == reactivating &&
      other.company == company &&
      other.pending == pending &&
      other.letter == letter &&
      other.number == number &&
      other.person == person &&
      setEquals(other.verified, verified) &&
      setEquals(other.changed, changed) &&
      other.pendingDestination == pendingDestination &&
      other.address == address &&
      other.prefillingAddress == prefillingAddress;

  @override
  int get hashCode => Object.hash(
    reactivating,
    companySessionToken,
    company,
    pending,
    letter,
    number,
    person,
    Object.hashAllUnordered(verified),
    Object.hashAllUnordered(changed),
    pendingDestination,
    address,
    prefillingAddress,
  );
}
