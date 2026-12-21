import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/proforma_qr.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_access_notifier.dart';
import 'package:seniat/features/invoicing/presentation/islr_return_notifier.dart';
import 'package:seniat/features/invoicing/presentation/islr_withholding_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/catalog_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/contingency_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/contingency_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatch_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatch_qr_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatch_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatches_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dpp_declaration_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_customization_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_document_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_books_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_certificate_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/islr_return_form_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/islr_return_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/islr_withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/my_code_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/note_qr_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/note_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/proforma_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/qr_reader_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/quick_charge_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_batch_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_voucher_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_permission_gate.dart';

/// Rutas del modulo de facturacion.
///
/// Todas van detras de `AppConfig.invoicingEnabled`: eso lo decide
/// `app_router`, que solo agrega [build] cuando el interruptor esta encendido.
/// Todas son GoRoutes **hermanas al primer nivel**, no anidadas, para que cada
/// pantalla se pueda abrir y probar sola.
///
/// A diferencia de las credenciales, aqui **el id va en la URL**: identifica un
/// documento del core, no "el del perfil activo".
abstract final class InvoicingRoutes {
  /// Inicio de Facturacion.
  static const String home = Routes.invoices;

  /// Parametro de query con la pestaña en que abre el Inicio de Facturacion.
  static const homeTabParam = 'pestana';

  /// Valor de [homeTabParam] de las facturas y notas recibidas. Cualquier
  /// otro abre Emitidas.
  static const homeReceivedTab = 'recibidas';

  /// Inicio de Facturacion abierto en Recibidas: el destino del aviso de una
  /// factura recibida.
  static const receivedPath = '$home?$homeTabParam=$homeReceivedTab';

  /// Vuelve al Inicio de Facturacion al terminar un proceso (factura,
  /// proforma, Facturar con QR).
  ///
  /// Saca lo que se apilo encima del Inicio que ya esta en la pila, como
  /// `_goToReview` del onboarding: un `go` lo dejaria solo, sin la flecha que
  /// regresa al Inicio de la app. Si no esta en la pila (se entro por el lector
  /// QR de la cabecera del Inicio), vuelve hasta la primera pantalla y lo abre
  /// encima, para que su flecha lleve al Inicio de la app.
  static void backToHome(BuildContext context) {
    final router = GoRouter.of(context);
    final matches = router.routerDelegate.currentConfiguration.matches;
    final index = matches.lastIndexWhere((m) => m.matchedLocation == home);
    if (index != -1) {
      for (var i = matches.length - 1; i > index; i--) {
        router.pop();
      }
      return;
    }
    if (!router.canPop() &&
        matches.firstOrNull?.matchedLocation != Routes.home) {
      router.go(Routes.home);
      unawaited(router.push(home));
      return;
    }
    while (router.canPop()) {
      router.pop();
    }
    unawaited(router.push(home));
  }

  /// Nueva factura.
  static const newInvoice = '/facturas/nueva';

  /// Nueva proforma.
  static const newProforma = '/facturas/proforma';

  /// Lector de codigos QR.
  static const qrReader = '/facturas/qr';

  /// Facturar con QR: cobrarle a un cliente cuyo codigo se leyo (o cuyo RIF
  /// se escribio). El RIF viaja en el query [quickChargeRifParam]; sin el se
  /// pide escribirlo.
  static const quickCharge = '/facturas/cobrar';

  /// Nombre del parametro de query con el RIF del cliente de [quickCharge].
  static const quickChargeRifParam = 'rif';

  /// Nombre del parametro de query que pone al lector en un modo.
  static const qrReaderModeParam = 'modo';

  /// Valor de [qrReaderModeParam] para leer solo el codigo de un cliente y
  /// devolver su RIF (el paso 1 de la factura).
  static const qrReaderClientMode = 'cliente';

  /// Ruta del lector en modo cliente: devuelve el RIF leido con `pop`.
  static const qrReaderClientPath =
      '$qrReader?$qrReaderModeParam=$qrReaderClientMode';

  /// Mi codigo para facturas.
  static const myCode = '/facturas/mi-codigo';

  /// Mi catalogo: lo que se vende, para facturar mas rapido.
  static const catalog = '/facturas/catalogo';

  /// Personalizacion de la factura: el logo de los documentos (11/12).
  static const customization = '/facturas/personalizacion';

  /// Documento (factura o proforma) por id.
  static const document = '/facturas/documento/:id';

  /// Nota de credito o debito sobre un documento.
  ///
  /// El tipo viaja en el query [noteKindParam]: `credito` o `debito`.
  static const note = '/facturas/documento/:id/nota';

  /// Comprobante de retencion de un documento.
  static const withholding = '/facturas/documento/:id/retencion';

  /// Aporte DPP (forma 99019).
  static const dpp = '/facturas/aporte-dpp';

  /// Renta (ISLR): las declaraciones que el core ofrece.
  static const islrReturns = '/facturas/renta';

  /// La planilla de renta del ejercicio [year] y la forma [form].
  static String islrReturnPath(int year, IslrReturnForm form) =>
      '$islrReturns/$year/${form.code}';

  /// Comprobante de retencion de ISLR de un documento recibido.
  static const islrWithholding = '/facturas/documento/:id/retencion-islr';

  /// Comprobantes de retencion pendientes (uno por uno).
  static const withholdingBatch = '/facturas/retenciones';

  /// Un comprobante de retencion por su id (agente o proveedor).
  static const withholdingVoucher = '/facturas/retenciones/comprobante/:id';

  /// Libros de compra y venta.
  static const books = '/facturas/libros';

  /// Certificado de facturacion.
  static const certificate = '/facturas/certificado';

  /// Contingencia.
  static const contingency = '/facturas/contingencia';

  /// Registrar una factura de contingencia (la emitida en papel).
  static const contingencyNew = '/facturas/contingencia/nueva';

  /// Nombre del parametro de query con el tipo de nota.
  static const noteKindParam = 'tipo';

  /// Ordenes de entrega y guias de despacho (11/12).
  static const dispatches = '/facturas/despachos';

  /// Asistente de un despacho nuevo. El tipo viaja en [dispatchTypeParam]
  /// (`orden` o `guia`) y la factura de la orden en [dispatchInvoiceParam].
  static const dispatchNew = '/facturas/despachos/nuevo';

  /// Un despacho por id.
  static const dispatch = '/facturas/despachos/:id';

  /// Parametro de query con el tipo de despacho nuevo.
  static const dispatchTypeParam = 'tipo';

  /// Valor de [dispatchTypeParam] de la guia de despacho.
  static const dispatchGuideValue = 'guia';

  /// Valor de [dispatchTypeParam] de la orden de entrega.
  static const dispatchOrderValue = 'orden';

  /// Parametro de query con la factura de la que nace el despacho.
  static const dispatchInvoiceParam = 'factura';

  /// Ruta de un despacho.
  static String dispatchPath(String id) =>
      '$dispatches/${Uri.encodeComponent(id)}';

  /// Ruta del asistente con el tipo [type] con que arranca y, si nace de
  /// una, la factura [invoiceId] (flujo unico: orden o guia).
  static String dispatchNewPath(DispatchType type, {String? invoiceId}) => Uri(
    path: dispatchNew,
    queryParameters: {
      dispatchTypeParam: type == DispatchType.dispatchGuide
          ? dispatchGuideValue
          : dispatchOrderValue,
      dispatchInvoiceParam: ?invoiceId,
    },
  ).toString();

  /// Ruta de «Facturar con QR» para el cliente [rif]; sin RIF, pide
  /// escribirlo.
  static String quickChargePath([String? rif]) => rif == null
      ? quickCharge
      : Uri(
          path: quickCharge,
          queryParameters: {quickChargeRifParam: rif},
        ).toString();

  /// Ruta de un documento. El id se codifica para que viaje en una sola pieza.
  static String documentPath(String id) =>
      '/facturas/documento/${Uri.encodeComponent(id)}';

  /// Ruta de una nota de credito o debito sobre el documento [id].
  static String notePath(String id, NoteKind kind) =>
      '${documentPath(id)}/nota?$noteKindParam=${kind.queryValue}';

  /// Ruta del comprobante de retencion del documento [id].
  static String withholdingPath(String id) => '${documentPath(id)}/retencion';

  /// Ruta de la retencion de ISLR del documento [id].
  static String islrWithholdingPath(String id) =>
      '${documentPath(id)}/retencion-islr';

  /// Ruta del comprobante de retencion [id].
  static String withholdingVoucherPath(String id) =>
      '/facturas/retenciones/comprobante/${Uri.encodeComponent(id)}';

  /// La pantalla del documento [id], con sus destinos.
  ///
  /// Con [fromQr] (el QR de firma de la web) la clave es el id: otro QR es
  /// otra proforma y otro estado, aunque la ruta sea la misma. Al volver sin
  /// nada debajo en la pila (se entro por el enlace, o tras abrir la factura
  /// en su lugar) se va al Inicio de la app: `pop` no tiene a donde.
  static Widget _documentScreen(
    BuildContext context,
    String id, {
    bool fromQr = false,
  }) {
    final canPop = context.canPop();
    // El boton de ISLR solo sale si el core ofrece la retencion para el
    // documento (cuenta designada, servicio publicado). Las acciones que el
    // rol no incluye quedan sin destino: el boton se atenua (notas) o no
    // aparece (convertir, retener). UX; el core valida.
    return Consumer(
      builder: (context, ref, _) => _documentView(
        context,
        id,
        fromQr: fromQr,
        canPop: canPop,
        islr: ref.watch(islrAvailableProvider(id)).value ?? false,
        mayNotes: ref.watch(
          invoicingCanProvider(InvoicingPermission.issueNotes),
        ),
        mayCreate: ref.watch(
          invoicingCanProvider(InvoicingPermission.createInvoices),
        ),
        mayWithhold: ref.watch(
          invoicingCanProvider(InvoicingPermission.generateWithholdings),
        ),
      ),
    );
  }

  static Widget _documentView(
    BuildContext context,
    String id, {
    required bool fromQr,
    required bool canPop,
    required bool islr,
    required bool mayNotes,
    required bool mayCreate,
    required bool mayWithhold,
  }) {
    return InvoiceDocumentScreen(
      key: fromQr ? ValueKey(id) : null,
      documentId: id,
      fromQr: fromQr,
      mayWithhold: mayWithhold,
      onBack: canPop ? context.pop : () => context.go(Routes.home),
      onIslrWithholding: islr
          ? () => unawaited(context.push(islrWithholdingPath(id)))
          : null,
      onCreditNote: mayNotes
          ? () => unawaited(context.push(notePath(id, NoteKind.credit)))
          : null,
      onDebitNote: mayNotes
          ? () => unawaited(context.push(notePath(id, NoteKind.debit)))
          : null,
      onConverted: mayCreate
          ? (invoiceId) => context.pushReplacement(documentPath(invoiceId))
          : null,
      onOpenInvoice: (invoiceId) =>
          context.pushReplacement(documentPath(invoiceId)),
      onWithholding: () => unawaited(context.push(withholdingPath(id))),
      onWithholdingVoucher: (voucherId) =>
          unawaited(context.push(withholdingVoucherPath(voucherId))),
      onNewDispatch: mayCreate
          ? (type) =>
                unawaited(context.push(dispatchNewPath(type, invoiceId: id)))
          : null,
      onDispatch: (dispatchId) =>
          unawaited(context.push(dispatchPath(dispatchId))),
    );
  }

  /// Deja pasar a [child] solo si el rol incluye [needs]; si no, explica el
  /// permiso que falta y vuelve (ver `InvoicingPermissionGate`).
  static Widget _guard(
    BuildContext context,
    List<InvoicingPermission> needs,
    Widget child,
  ) => InvoicingPermissionGate(
    needs: needs,
    onBack: context.canPop() ? context.pop : () => context.go(Routes.home),
    child: child,
  );

  /// Construye las rutas.
  static List<RouteBase> build() => [
    GoRoute(
      path: home,
      builder: (context, state) => Consumer(
        // El acceso al aporte DPP solo sale si el core lo ofrece.
        builder: (context, ref, _) => InvoicingScreen(
          onDpp: (ref.watch(dppAvailableProvider).value ?? false)
              ? () => unawaited(context.push(dpp))
              : null,
          onIslrReturn: (ref.watch(islrReturnAvailableProvider).value ?? false)
              ? () => unawaited(context.push(islrReturns))
              : null,
          initialTab: state.uri.queryParameters[homeTabParam] == homeReceivedTab
              ? DocumentTab.received
              : DocumentTab.issued,
          onBack: context.canPop() ? context.pop : null,
          onNewInvoice: () => unawaited(context.push(newInvoice)),
          onNewProforma: () => unawaited(context.push(newProforma)),
          onQrInvoice: () => unawaited(context.push(qrReader)),
          onBooks: () => unawaited(context.push(books)),
          onCertificate: () => unawaited(context.push(certificate)),
          onMyCode: () => unawaited(context.push(myCode)),
          onCatalog: () => unawaited(context.push(catalog)),
          onCustomization: () => unawaited(context.push(customization)),
          onDocument: (id) => unawaited(context.push(documentPath(id))),
          onWithholdings: () => unawaited(context.push(withholdingBatch)),
          onDispatches: () => unawaited(context.push(dispatches)),
        ),
      ),
    ),
    GoRoute(
      path: islrReturns,
      builder: (context, state) => IslrReturnScreen(
        onBack: context.canPop() ? context.pop : null,
        onOpen: (year, form) =>
            unawaited(context.push(islrReturnPath(year, form))),
      ),
    ),
    GoRoute(
      path: '$islrReturns/:year/:form',
      builder: (context, state) {
        final year = int.tryParse(state.pathParameters['year'] ?? '');
        final form = IslrReturnForm.fromCode(
          state.pathParameters['form'] ?? '',
        );
        if (year == null || form == null) {
          return IslrReturnScreen(
            onBack: context.canPop() ? context.pop : null,
          );
        }
        return IslrReturnFormScreen(
          year: year,
          form: form,
          onBack: context.canPop() ? context.pop : null,
        );
      },
    ),
    GoRoute(
      path: dpp,
      builder: (context, state) =>
          DppDeclarationScreen(onBack: context.canPop() ? context.pop : null),
    ),
    GoRoute(
      path: dispatches,
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.createInvoices],
        DispatchesScreen(
          onBack: context.canPop() ? context.pop : null,
          onDispatch: (id) => unawaited(context.push(dispatchPath(id))),
          onNewOrder: () => unawaited(
            context.push(dispatchNewPath(DispatchType.deliveryOrder)),
          ),
          onNewGuide: () => unawaited(
            context.push(dispatchNewPath(DispatchType.dispatchGuide)),
          ),
        ),
      ),
    ),
    // Antes que `dispatch`: `nuevo` no es un id.
    GoRoute(
      path: dispatchNew,
      builder: (context, state) {
        final params = state.uri.queryParameters;
        return _guard(
          context,
          const [InvoicingPermission.createInvoices],
          DispatchNewScreen(
            type: params[dispatchTypeParam] == dispatchGuideValue
                ? DispatchType.dispatchGuide
                : DispatchType.deliveryOrder,
            invoiceId: params[dispatchInvoiceParam],
            onBack: context.canPop() ? context.pop : null,
            onDispatch: (id) => context.pushReplacement(dispatchPath(id)),
            onCertificate: () => unawaited(context.push(certificate)),
          ),
        );
      },
    ),
    GoRoute(
      path: dispatch,
      builder: (context, state) => DispatchScreen(
        dispatchId: state.pathParameters['id']!,
        onBack: context.canPop() ? context.pop : () => context.go(Routes.home),
        onInvoice: (id) => unawaited(context.push(documentPath(id))),
        onInvoiceGuide: (guide) =>
            unawaited(context.push(newInvoice, extra: guide)),
      ),
    ),
    GoRoute(
      path: customization,
      builder: (context, state) => InvoiceCustomizationScreen(
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
    GoRoute(
      path: catalog,
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.viewInvoices],
        CatalogScreen(onBack: context.canPop() ? context.pop : null),
      ),
    ),
    GoRoute(
      path: newInvoice,
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.createInvoices],
        InvoiceNewScreen(
          onBack: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
          onDocument: (id) => context.pushReplacement(documentPath(id)),
          onCertificate: () => unawaited(context.push(certificate)),
          onHome: () => backToHome(context),
          onScanClient: () => context.push<String>(qrReaderClientPath),
          // «Facturar esta orden/guía» llega con el despacho en `extra`.
          fromGuide: switch (state.extra) {
            final Dispatch guide => guide,
            _ => null,
          },
        ),
      ),
    ),
    GoRoute(
      path: newProforma,
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.createInvoices],
        ProformaNewScreen(
          onBack: context.canPop() ? context.pop : null,
          onDocument: (id) => context.pushReplacement(documentPath(id)),
          onCertificate: () => unawaited(context.push(certificate)),
          onHome: () => backToHome(context),
          onScanClient: () => context.push<String>(qrReaderClientPath),
        ),
      ),
    ),
    GoRoute(
      path: qrReader,
      builder: (context, state) {
        final clientOnly =
            state.uri.queryParameters[qrReaderModeParam] == qrReaderClientMode;
        return Consumer(
          builder: (context, ref, _) => QrReaderScreen(
            cameraFactory: ref.read(cameraFacadeFactoryProvider),
            scanner: ref.read(qrScannerServiceProvider),
            clientOnly: clientOnly,
            onBack: context.canPop() ? context.pop : null,
            // Desde el asistente, el RIF vuelve a quien abrio el lector. Si
            // no, reemplaza al lector: «volver» desde la pantalla siguiente
            // regresa a donde se abrio, no a la camara.
            onClient: (rif) => clientOnly
                ? context.pop(rif)
                : context.pushReplacement(quickChargePath(rif)),
            onCode: clientOnly
                ? null
                : (uri) => context.pushReplacement(uri.toString()),
            // Teclear el RIF reemplaza al lector por la pantalla de cobro.
            onTypeRif: clientOnly
                ? null
                : () => context.pushReplacement(quickChargePath()),
          ),
        );
      },
    ),
    GoRoute(
      path: quickCharge,
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.createInvoices],
        QuickChargeScreen(
          rif: state.uri.queryParameters[quickChargeRifParam],
          onBack: context.canPop() ? context.pop : null,
          // Otro cliente: vuelve al lector, en el lugar de esta pantalla.
          onScan: () => context.pushReplacement(qrReader),
          onDocument: (id) => unawaited(context.push(documentPath(id))),
          onCertificate: () => unawaited(context.push(certificate)),
          onHome: () => backToHome(context),
        ),
      ),
    ),
    GoRoute(
      path: myCode,
      builder: (context, state) =>
          MyCodeScreen(onBack: context.canPop() ? context.pop : null),
    ),
    GoRoute(
      path: withholdingBatch,
      builder: (context, state) => _guard(
        context,
        const [
          InvoicingPermission.viewInvoices,
          InvoicingPermission.generateWithholdings,
        ],
        WithholdingBatchScreen(
          onBack: context.canPop() ? context.pop : null,
          onWithholding: (id) => unawaited(context.push(withholdingPath(id))),
        ),
      ),
    ),
    GoRoute(
      path: withholdingVoucher,
      builder: (context, state) => WithholdingVoucherScreen(
        voucherId: state.pathParameters['id']!,
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
    GoRoute(
      path: books,
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.viewInvoices],
        InvoicingBooksScreen(
          onBack: context.canPop() ? context.pop : null,
          onDocument: (id) => unawaited(context.push(documentPath(id))),
        ),
      ),
    ),
    GoRoute(
      path: certificate,
      // Tambien la abre el enlace de la web para revocar,
      // `seniat://app/facturas/certificado`: sin nada debajo, Volver va al
      // Inicio de la app, como los otros enlaces.
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.manageCertificate],
        InvoicingCertificateScreen(
          onBack: context.canPop()
              ? context.pop
              : () => context.go(Routes.home),
          onRequest: () => unawaited(context.push(Routes.certificateRequest)),
        ),
      ),
    ),
    GoRoute(
      path: contingency,
      builder: (context, state) => ContingencyScreen(
        onBack: context.canPop() ? context.pop : null,
        onNew: () => unawaited(context.push(contingencyNew)),
        onDocument: (id) => unawaited(context.push(documentPath(id))),
      ),
    ),
    GoRoute(
      path: contingencyNew,
      builder: (context, state) => ContingencyNewScreen(
        onBack: context.canPop() ? context.pop : null,
        onDocument: (id) => unawaited(context.push(documentPath(id))),
        onRegistered: (id) => context.pushReplacement(documentPath(id)),
      ),
    ),
    GoRoute(
      path: document,
      builder: (context, state) => _guard(
        context,
        const [InvoicingPermission.viewInvoices],
        _documentScreen(context, state.pathParameters['id']!),
      ),
    ),
    // El QR de firma de la web, `seniat://app/factura?proforma=<id>`: abre
    // la proforma en su pantalla de documento, lista para firmar. Un id que
    // no es un UUID llega igual y la pantalla dice que el enlace no sirve.
    GoRoute(
      path: Routes.signProforma,
      builder: (context, state) {
        final raw = state.uri.queryParameters[Routes.signProformaParam];
        return _guard(
          context,
          const [
            InvoicingPermission.viewInvoices,
            InvoicingPermission.createInvoices,
          ],
          _documentScreen(
            context,
            proformaIdFrom(raw) ?? raw ?? '',
            fromQr: true,
          ),
        );
      },
    ),
    // El QR de una nota de la web, `seniat://app/nota?d=<base64url>`: la
    // pantalla lee y valida el parametro y explica cada rechazo. La clave es
    // el contenido: otro QR es otra nota y otro estado.
    GoRoute(
      path: Routes.signNote,
      builder: (context, state) {
        final payload = state.uri.queryParameters[Routes.signNoteParam];
        return _guard(
          context,
          const [InvoicingPermission.issueNotes],
          NoteQrScreen(
            key: ValueKey(payload),
            payload: payload,
            onBack: context.canPop()
                ? context.pop
                : () => context.go(Routes.home),
            onDocument: (id) => context.pushReplacement(documentPath(id)),
            onCertificate: () => unawaited(context.push(certificate)),
            onNoteInApp: (id, kind) =>
                context.pushReplacement(notePath(id, kind)),
          ),
        );
      },
    ),
    // El QR de un despacho de la web, `seniat://app/despacho?d=<base64url>`,
    // igual que el de la nota: la pantalla valida el parametro y explica el
    // rechazo; otro QR es otro despacho y otro estado.
    GoRoute(
      path: Routes.signDispatch,
      builder: (context, state) {
        final payload = state.uri.queryParameters[Routes.signDispatchParam];
        return DispatchQrScreen(
          key: ValueKey(payload),
          payload: payload,
          onBack: context.canPop()
              ? context.pop
              : () => context.go(Routes.home),
          onDispatch: (id) => context.pushReplacement(dispatchPath(id)),
          onCertificate: () => unawaited(context.push(certificate)),
          onNewInApp: (type, invoiceId) => context.pushReplacement(
            dispatchNewPath(type, invoiceId: invoiceId),
          ),
        );
      },
    ),
    GoRoute(
      path: note,
      builder: (context, state) => _guard(
        context,
        const [
          InvoicingPermission.viewInvoices,
          InvoicingPermission.issueNotes,
        ],
        NoteScreen(
          documentId: state.pathParameters['id']!,
          kind: NoteKind.fromQuery(state.uri.queryParameters[noteKindParam]),
          onBack: context.canPop() ? context.pop : null,
          onDocument: (id) => context.pushReplacement(documentPath(id)),
          onCertificate: () => unawaited(context.push(certificate)),
        ),
      ),
    ),
    GoRoute(
      path: islrWithholding,
      builder: (context, state) => IslrWithholdingScreen(
        documentId: state.pathParameters['id']!,
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
    GoRoute(
      path: withholding,
      builder: (context, state) => WithholdingScreen(
        documentId: state.pathParameters['id']!,
        onBack: context.canPop() ? context.pop : null,
        onCertificate: () => unawaited(context.push(certificate)),
      ),
    ),
  ];
}
