// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_draft_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El asistente de la factura (`proforma` falso) o la proforma nueva.
///
/// Carga el modulo (certificado activo; de la lectura compartida, ver
/// `InvoicingModuleCache`) y al emisor. Los datos que se
/// escriben viven en la pantalla; aqui estan las acciones contra el core. La
/// factura se emite en dos pasos: se crea la proforma y se convierte. Las
/// llaves de idempotencia y el id de la proforma creada se guardan mientras
/// la firma falle, para que un reintento solo convierta y nunca cree una
/// segunda proforma.
///
/// Si la conversion termina en un fallo ambiguo (red, tiempo agotado, 5xx:
/// el core pudo emitir la factura sin que lo supieramos), antes de crear
/// otra proforma o de convertir de nuevo se consulta la proforma: si ya esta
/// convertida se recupera su factura en vez de emitir una segunda. Lo
/// guardado solo se olvida tras un resultado definitivo, o cuando los datos
/// cambiaron y se sabe que la proforma no se convirtio.

@ProviderFor(DocumentDraftNotifier)
final documentDraftProvider = DocumentDraftNotifierFamily._();

/// El asistente de la factura (`proforma` falso) o la proforma nueva.
///
/// Carga el modulo (certificado activo; de la lectura compartida, ver
/// `InvoicingModuleCache`) y al emisor. Los datos que se
/// escriben viven en la pantalla; aqui estan las acciones contra el core. La
/// factura se emite en dos pasos: se crea la proforma y se convierte. Las
/// llaves de idempotencia y el id de la proforma creada se guardan mientras
/// la firma falle, para que un reintento solo convierta y nunca cree una
/// segunda proforma.
///
/// Si la conversion termina en un fallo ambiguo (red, tiempo agotado, 5xx:
/// el core pudo emitir la factura sin que lo supieramos), antes de crear
/// otra proforma o de convertir de nuevo se consulta la proforma: si ya esta
/// convertida se recupera su factura en vez de emitir una segunda. Lo
/// guardado solo se olvida tras un resultado definitivo, o cuando los datos
/// cambiaron y se sabe que la proforma no se convirtio.
final class DocumentDraftNotifierProvider
    extends $AsyncNotifierProvider<DocumentDraftNotifier, DraftContext> {
  /// El asistente de la factura (`proforma` falso) o la proforma nueva.
  ///
  /// Carga el modulo (certificado activo; de la lectura compartida, ver
  /// `InvoicingModuleCache`) y al emisor. Los datos que se
  /// escriben viven en la pantalla; aqui estan las acciones contra el core. La
  /// factura se emite en dos pasos: se crea la proforma y se convierte. Las
  /// llaves de idempotencia y el id de la proforma creada se guardan mientras
  /// la firma falle, para que un reintento solo convierta y nunca cree una
  /// segunda proforma.
  ///
  /// Si la conversion termina en un fallo ambiguo (red, tiempo agotado, 5xx:
  /// el core pudo emitir la factura sin que lo supieramos), antes de crear
  /// otra proforma o de convertir de nuevo se consulta la proforma: si ya esta
  /// convertida se recupera su factura en vez de emitir una segunda. Lo
  /// guardado solo se olvida tras un resultado definitivo, o cuando los datos
  /// cambiaron y se sabe que la proforma no se convirtio.
  DocumentDraftNotifierProvider._({
    required DocumentDraftNotifierFamily super.from,
    required bool super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'documentDraftProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$documentDraftNotifierHash();

  @override
  String toString() {
    return r'documentDraftProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DocumentDraftNotifier create() => DocumentDraftNotifier();

  @override
  bool operator ==(Object other) {
    return other is DocumentDraftNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$documentDraftNotifierHash() =>
    r'5919889e0cc457f08649cc9dbacd346cf851ce29';

/// El asistente de la factura (`proforma` falso) o la proforma nueva.
///
/// Carga el modulo (certificado activo; de la lectura compartida, ver
/// `InvoicingModuleCache`) y al emisor. Los datos que se
/// escriben viven en la pantalla; aqui estan las acciones contra el core. La
/// factura se emite en dos pasos: se crea la proforma y se convierte. Las
/// llaves de idempotencia y el id de la proforma creada se guardan mientras
/// la firma falle, para que un reintento solo convierta y nunca cree una
/// segunda proforma.
///
/// Si la conversion termina en un fallo ambiguo (red, tiempo agotado, 5xx:
/// el core pudo emitir la factura sin que lo supieramos), antes de crear
/// otra proforma o de convertir de nuevo se consulta la proforma: si ya esta
/// convertida se recupera su factura en vez de emitir una segunda. Lo
/// guardado solo se olvida tras un resultado definitivo, o cuando los datos
/// cambiaron y se sabe que la proforma no se convirtio.

final class DocumentDraftNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          DocumentDraftNotifier,
          AsyncValue<DraftContext>,
          DraftContext,
          FutureOr<DraftContext>,
          bool
        > {
  DocumentDraftNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'documentDraftProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El asistente de la factura (`proforma` falso) o la proforma nueva.
  ///
  /// Carga el modulo (certificado activo; de la lectura compartida, ver
  /// `InvoicingModuleCache`) y al emisor. Los datos que se
  /// escriben viven en la pantalla; aqui estan las acciones contra el core. La
  /// factura se emite en dos pasos: se crea la proforma y se convierte. Las
  /// llaves de idempotencia y el id de la proforma creada se guardan mientras
  /// la firma falle, para que un reintento solo convierta y nunca cree una
  /// segunda proforma.
  ///
  /// Si la conversion termina en un fallo ambiguo (red, tiempo agotado, 5xx:
  /// el core pudo emitir la factura sin que lo supieramos), antes de crear
  /// otra proforma o de convertir de nuevo se consulta la proforma: si ya esta
  /// convertida se recupera su factura en vez de emitir una segunda. Lo
  /// guardado solo se olvida tras un resultado definitivo, o cuando los datos
  /// cambiaron y se sabe que la proforma no se convirtio.

  DocumentDraftNotifierProvider call(bool proforma) =>
      DocumentDraftNotifierProvider._(argument: proforma, from: this);

  @override
  String toString() => r'documentDraftProvider';
}

/// El asistente de la factura (`proforma` falso) o la proforma nueva.
///
/// Carga el modulo (certificado activo; de la lectura compartida, ver
/// `InvoicingModuleCache`) y al emisor. Los datos que se
/// escriben viven en la pantalla; aqui estan las acciones contra el core. La
/// factura se emite en dos pasos: se crea la proforma y se convierte. Las
/// llaves de idempotencia y el id de la proforma creada se guardan mientras
/// la firma falle, para que un reintento solo convierta y nunca cree una
/// segunda proforma.
///
/// Si la conversion termina en un fallo ambiguo (red, tiempo agotado, 5xx:
/// el core pudo emitir la factura sin que lo supieramos), antes de crear
/// otra proforma o de convertir de nuevo se consulta la proforma: si ya esta
/// convertida se recupera su factura en vez de emitir una segunda. Lo
/// guardado solo se olvida tras un resultado definitivo, o cuando los datos
/// cambiaron y se sabe que la proforma no se convirtio.

abstract class _$DocumentDraftNotifier extends $AsyncNotifier<DraftContext> {
  late final _$args = ref.$arg as bool;
  bool get proforma => _$args;

  FutureOr<DraftContext> build(bool proforma);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<DraftContext>, DraftContext>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DraftContext>, DraftContext>,
              AsyncValue<DraftContext>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
