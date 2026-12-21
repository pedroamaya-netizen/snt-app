// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'declarations_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de las declaraciones.

@ProviderFor(declarationsRepository)
final declarationsRepositoryProvider = DeclarationsRepositoryProvider._();

/// Repositorio de las declaraciones.

final class DeclarationsRepositoryProvider
    extends
        $FunctionalProvider<
          DeclarationsRepository,
          DeclarationsRepository,
          DeclarationsRepository
        >
    with $Provider<DeclarationsRepository> {
  /// Repositorio de las declaraciones.
  DeclarationsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'declarationsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$declarationsRepositoryHash();

  @$internal
  @override
  $ProviderElement<DeclarationsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeclarationsRepository create(Ref ref) {
    return declarationsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeclarationsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeclarationsRepository>(value),
    );
  }
}

String _$declarationsRepositoryHash() =>
    r'aed6fc048bdbdec72b5da331c3686d46d175ffaf';

/// La declaracion de IVA de un mes: lo que el core dice de ella y, con
/// [present], la presentacion firmada. `null` si el core todavia no publica
/// el servicio (la tarjeta se oculta).

@ProviderFor(VatDeclarationNotifier)
final vatDeclarationProvider = VatDeclarationNotifierFamily._();

/// La declaracion de IVA de un mes: lo que el core dice de ella y, con
/// [present], la presentacion firmada. `null` si el core todavia no publica
/// el servicio (la tarjeta se oculta).
final class VatDeclarationNotifierProvider
    extends
        $AsyncNotifierProvider<VatDeclarationNotifier, VatDeclarationState?> {
  /// La declaracion de IVA de un mes: lo que el core dice de ella y, con
  /// [present], la presentacion firmada. `null` si el core todavia no publica
  /// el servicio (la tarjeta se oculta).
  VatDeclarationNotifierProvider._({
    required VatDeclarationNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'vatDeclarationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vatDeclarationNotifierHash();

  @override
  String toString() {
    return r'vatDeclarationProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  VatDeclarationNotifier create() => VatDeclarationNotifier();

  @override
  bool operator ==(Object other) {
    return other is VatDeclarationNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vatDeclarationNotifierHash() =>
    r'76d19ff1688fe05160bed0a17bb6ff3b03bfc77b';

/// La declaracion de IVA de un mes: lo que el core dice de ella y, con
/// [present], la presentacion firmada. `null` si el core todavia no publica
/// el servicio (la tarjeta se oculta).

final class VatDeclarationNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          VatDeclarationNotifier,
          AsyncValue<VatDeclarationState?>,
          VatDeclarationState?,
          FutureOr<VatDeclarationState?>,
          String
        > {
  VatDeclarationNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'vatDeclarationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La declaracion de IVA de un mes: lo que el core dice de ella y, con
  /// [present], la presentacion firmada. `null` si el core todavia no publica
  /// el servicio (la tarjeta se oculta).

  VatDeclarationNotifierProvider call(String period) =>
      VatDeclarationNotifierProvider._(argument: period, from: this);

  @override
  String toString() => r'vatDeclarationProvider';
}

/// La declaracion de IVA de un mes: lo que el core dice de ella y, con
/// [present], la presentacion firmada. `null` si el core todavia no publica
/// el servicio (la tarjeta se oculta).

abstract class _$VatDeclarationNotifier
    extends $AsyncNotifier<VatDeclarationState?> {
  late final _$args = ref.$arg as String;
  String get period => _$args;

  FutureOr<VatDeclarationState?> build(String period);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<VatDeclarationState?>, VatDeclarationState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<VatDeclarationState?>,
                VatDeclarationState?
              >,
              AsyncValue<VatDeclarationState?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// La forma 35 (retenciones de IVA) de una quincena del agente: lo que el
/// core dice de ella y, con [present], la presentacion firmada. `null` si el
/// core todavia no publica el servicio (la tarjeta se oculta); si la cuenta
/// no es agente, el `build` falla con `NO_ES_AGENTE_RETENCION`.

@ProviderFor(WithholdingDeclarationNotifier)
final withholdingDeclarationProvider = WithholdingDeclarationNotifierFamily._();

/// La forma 35 (retenciones de IVA) de una quincena del agente: lo que el
/// core dice de ella y, con [present], la presentacion firmada. `null` si el
/// core todavia no publica el servicio (la tarjeta se oculta); si la cuenta
/// no es agente, el `build` falla con `NO_ES_AGENTE_RETENCION`.
final class WithholdingDeclarationNotifierProvider
    extends
        $AsyncNotifierProvider<
          WithholdingDeclarationNotifier,
          WithholdingDeclarationState?
        > {
  /// La forma 35 (retenciones de IVA) de una quincena del agente: lo que el
  /// core dice de ella y, con [present], la presentacion firmada. `null` si el
  /// core todavia no publica el servicio (la tarjeta se oculta); si la cuenta
  /// no es agente, el `build` falla con `NO_ES_AGENTE_RETENCION`.
  WithholdingDeclarationNotifierProvider._({
    required WithholdingDeclarationNotifierFamily super.from,
    required (String, Fortnight) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'withholdingDeclarationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$withholdingDeclarationNotifierHash();

  @override
  String toString() {
    return r'withholdingDeclarationProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  WithholdingDeclarationNotifier create() => WithholdingDeclarationNotifier();

  @override
  bool operator ==(Object other) {
    return other is WithholdingDeclarationNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$withholdingDeclarationNotifierHash() =>
    r'add07d8fb28001ca0d897d3a66eba06ea0b90fb7';

/// La forma 35 (retenciones de IVA) de una quincena del agente: lo que el
/// core dice de ella y, con [present], la presentacion firmada. `null` si el
/// core todavia no publica el servicio (la tarjeta se oculta); si la cuenta
/// no es agente, el `build` falla con `NO_ES_AGENTE_RETENCION`.

final class WithholdingDeclarationNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          WithholdingDeclarationNotifier,
          AsyncValue<WithholdingDeclarationState?>,
          WithholdingDeclarationState?,
          FutureOr<WithholdingDeclarationState?>,
          (String, Fortnight)
        > {
  WithholdingDeclarationNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'withholdingDeclarationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La forma 35 (retenciones de IVA) de una quincena del agente: lo que el
  /// core dice de ella y, con [present], la presentacion firmada. `null` si el
  /// core todavia no publica el servicio (la tarjeta se oculta); si la cuenta
  /// no es agente, el `build` falla con `NO_ES_AGENTE_RETENCION`.

  WithholdingDeclarationNotifierProvider call(
    String period,
    Fortnight fortnight,
  ) => WithholdingDeclarationNotifierProvider._(
    argument: (period, fortnight),
    from: this,
  );

  @override
  String toString() => r'withholdingDeclarationProvider';
}

/// La forma 35 (retenciones de IVA) de una quincena del agente: lo que el
/// core dice de ella y, con [present], la presentacion firmada. `null` si el
/// core todavia no publica el servicio (la tarjeta se oculta); si la cuenta
/// no es agente, el `build` falla con `NO_ES_AGENTE_RETENCION`.

abstract class _$WithholdingDeclarationNotifier
    extends $AsyncNotifier<WithholdingDeclarationState?> {
  late final _$args = ref.$arg as (String, Fortnight);
  String get period => _$args.$1;
  Fortnight get fortnight => _$args.$2;

  FutureOr<WithholdingDeclarationState?> build(
    String period,
    Fortnight fortnight,
  );
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<WithholdingDeclarationState?>,
              WithholdingDeclarationState?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<WithholdingDeclarationState?>,
                WithholdingDeclarationState?
              >,
              AsyncValue<WithholdingDeclarationState?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// La forma 99021 (IGTF) de una quincena: la planilla que el core arma con
/// las facturas emitidas y, con [present], la presentacion firmada. `null`
/// si el core todavia no publica el servicio; si la cuenta no percibe IGTF,
/// el `build` falla con `NO_PERCIBE_IGTF` (la tarjeta se oculta).

@ProviderFor(IgtfDeclarationNotifier)
final igtfDeclarationProvider = IgtfDeclarationNotifierFamily._();

/// La forma 99021 (IGTF) de una quincena: la planilla que el core arma con
/// las facturas emitidas y, con [present], la presentacion firmada. `null`
/// si el core todavia no publica el servicio; si la cuenta no percibe IGTF,
/// el `build` falla con `NO_PERCIBE_IGTF` (la tarjeta se oculta).
final class IgtfDeclarationNotifierProvider
    extends
        $AsyncNotifierProvider<IgtfDeclarationNotifier, IgtfDeclarationState?> {
  /// La forma 99021 (IGTF) de una quincena: la planilla que el core arma con
  /// las facturas emitidas y, con [present], la presentacion firmada. `null`
  /// si el core todavia no publica el servicio; si la cuenta no percibe IGTF,
  /// el `build` falla con `NO_PERCIBE_IGTF` (la tarjeta se oculta).
  IgtfDeclarationNotifierProvider._({
    required IgtfDeclarationNotifierFamily super.from,
    required (String, Fortnight) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'igtfDeclarationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$igtfDeclarationNotifierHash();

  @override
  String toString() {
    return r'igtfDeclarationProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  IgtfDeclarationNotifier create() => IgtfDeclarationNotifier();

  @override
  bool operator ==(Object other) {
    return other is IgtfDeclarationNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$igtfDeclarationNotifierHash() =>
    r'f73ae689f938af7965179f001808d785cb8814ec';

/// La forma 99021 (IGTF) de una quincena: la planilla que el core arma con
/// las facturas emitidas y, con [present], la presentacion firmada. `null`
/// si el core todavia no publica el servicio; si la cuenta no percibe IGTF,
/// el `build` falla con `NO_PERCIBE_IGTF` (la tarjeta se oculta).

final class IgtfDeclarationNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          IgtfDeclarationNotifier,
          AsyncValue<IgtfDeclarationState?>,
          IgtfDeclarationState?,
          FutureOr<IgtfDeclarationState?>,
          (String, Fortnight)
        > {
  IgtfDeclarationNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'igtfDeclarationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La forma 99021 (IGTF) de una quincena: la planilla que el core arma con
  /// las facturas emitidas y, con [present], la presentacion firmada. `null`
  /// si el core todavia no publica el servicio; si la cuenta no percibe IGTF,
  /// el `build` falla con `NO_PERCIBE_IGTF` (la tarjeta se oculta).

  IgtfDeclarationNotifierProvider call(String period, Fortnight fortnight) =>
      IgtfDeclarationNotifierProvider._(
        argument: (period, fortnight),
        from: this,
      );

  @override
  String toString() => r'igtfDeclarationProvider';
}

/// La forma 99021 (IGTF) de una quincena: la planilla que el core arma con
/// las facturas emitidas y, con [present], la presentacion firmada. `null`
/// si el core todavia no publica el servicio; si la cuenta no percibe IGTF,
/// el `build` falla con `NO_PERCIBE_IGTF` (la tarjeta se oculta).

abstract class _$IgtfDeclarationNotifier
    extends $AsyncNotifier<IgtfDeclarationState?> {
  late final _$args = ref.$arg as (String, Fortnight);
  String get period => _$args.$1;
  Fortnight get fortnight => _$args.$2;

  FutureOr<IgtfDeclarationState?> build(String period, Fortnight fortnight);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<IgtfDeclarationState?>, IgtfDeclarationState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<IgtfDeclarationState?>,
                IgtfDeclarationState?
              >,
              AsyncValue<IgtfDeclarationState?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// Si el core ofrece el aporte DPP (forma 99019): responde para el mes
/// anterior. Un fallo o un 404 cuentan como que no: es solo para mostrar u
/// ocultar el acceso.

@ProviderFor(dppAvailable)
final dppAvailableProvider = DppAvailableProvider._();

/// Si el core ofrece el aporte DPP (forma 99019): responde para el mes
/// anterior. Un fallo o un 404 cuentan como que no: es solo para mostrar u
/// ocultar el acceso.

final class DppAvailableProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Si el core ofrece el aporte DPP (forma 99019): responde para el mes
  /// anterior. Un fallo o un 404 cuentan como que no: es solo para mostrar u
  /// ocultar el acceso.
  DppAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'dppAvailableProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dppAvailableHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return dppAvailable(ref);
  }
}

String _$dppAvailableHash() => r'81378a065ace3dc924ab2216dc1d37005ee450f1';

/// El calculo del core del aporte DPP para [employees] empleados (y, si se
/// dan, [declaredSalariesCents]) en el mes [period].

@ProviderFor(dppCalculation)
final dppCalculationProvider = DppCalculationFamily._();

/// El calculo del core del aporte DPP para [employees] empleados (y, si se
/// dan, [declaredSalariesCents]) en el mes [period].

final class DppCalculationProvider
    extends
        $FunctionalProvider<
          AsyncValue<DppCalculation>,
          DppCalculation,
          FutureOr<DppCalculation>
        >
    with $FutureModifier<DppCalculation>, $FutureProvider<DppCalculation> {
  /// El calculo del core del aporte DPP para [employees] empleados (y, si se
  /// dan, [declaredSalariesCents]) en el mes [period].
  DppCalculationProvider._({
    required DppCalculationFamily super.from,
    required (String, int, int?) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'dppCalculationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dppCalculationHash();

  @override
  String toString() {
    return r'dppCalculationProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<DppCalculation> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DppCalculation> create(Ref ref) {
    final argument = this.argument as (String, int, int?);
    return dppCalculation(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is DppCalculationProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dppCalculationHash() => r'601c2b0bef17b31e5319e43e817a97ac8905e531';

/// El calculo del core del aporte DPP para [employees] empleados (y, si se
/// dan, [declaredSalariesCents]) en el mes [period].

final class DppCalculationFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<DppCalculation>,
          (String, int, int?)
        > {
  DppCalculationFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'dppCalculationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El calculo del core del aporte DPP para [employees] empleados (y, si se
  /// dan, [declaredSalariesCents]) en el mes [period].

  DppCalculationProvider call(
    String period,
    int employees,
    int? declaredSalariesCents,
  ) => DppCalculationProvider._(
    argument: (period, employees, declaredSalariesCents),
    from: this,
  );

  @override
  String toString() => r'dppCalculationProvider';
}

/// La declaracion del aporte DPP de un mes: lo que el core dice de ella y,
/// con [present], la presentacion firmada. `null` si el core todavia no
/// publica el servicio.

@ProviderFor(DppDeclarationNotifier)
final dppDeclarationProvider = DppDeclarationNotifierFamily._();

/// La declaracion del aporte DPP de un mes: lo que el core dice de ella y,
/// con [present], la presentacion firmada. `null` si el core todavia no
/// publica el servicio.
final class DppDeclarationNotifierProvider
    extends
        $AsyncNotifierProvider<DppDeclarationNotifier, DppDeclarationState?> {
  /// La declaracion del aporte DPP de un mes: lo que el core dice de ella y,
  /// con [present], la presentacion firmada. `null` si el core todavia no
  /// publica el servicio.
  DppDeclarationNotifierProvider._({
    required DppDeclarationNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'dppDeclarationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dppDeclarationNotifierHash();

  @override
  String toString() {
    return r'dppDeclarationProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DppDeclarationNotifier create() => DppDeclarationNotifier();

  @override
  bool operator ==(Object other) {
    return other is DppDeclarationNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dppDeclarationNotifierHash() =>
    r'5bc26822329e6784f6374f76d2f160a53c10a802';

/// La declaracion del aporte DPP de un mes: lo que el core dice de ella y,
/// con [present], la presentacion firmada. `null` si el core todavia no
/// publica el servicio.

final class DppDeclarationNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          DppDeclarationNotifier,
          AsyncValue<DppDeclarationState?>,
          DppDeclarationState?,
          FutureOr<DppDeclarationState?>,
          String
        > {
  DppDeclarationNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'dppDeclarationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La declaracion del aporte DPP de un mes: lo que el core dice de ella y,
  /// con [present], la presentacion firmada. `null` si el core todavia no
  /// publica el servicio.

  DppDeclarationNotifierProvider call(String period) =>
      DppDeclarationNotifierProvider._(argument: period, from: this);

  @override
  String toString() => r'dppDeclarationProvider';
}

/// La declaracion del aporte DPP de un mes: lo que el core dice de ella y,
/// con [present], la presentacion firmada. `null` si el core todavia no
/// publica el servicio.

abstract class _$DppDeclarationNotifier
    extends $AsyncNotifier<DppDeclarationState?> {
  late final _$args = ref.$arg as String;
  String get period => _$args;

  FutureOr<DppDeclarationState?> build(String period);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<DppDeclarationState?>, DppDeclarationState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<DppDeclarationState?>,
                DppDeclarationState?
              >,
              AsyncValue<DppDeclarationState?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
