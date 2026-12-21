import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/document_tracking_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/document_detail.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

import '../../../support/document_detail_fixtures.dart';

final DateTime _at = DateTime.parse('2026-12-11T09:15:00-04:00');

DocumentTrackingEvent _issued() => DocumentTrackingEvent(
  type: DocumentTrackingType.issued,
  state: DocumentTrackingState.done,
  at: _at,
);

DocumentTrackingEvent _notice(
  DocumentTrackingState state, {
  String? to = 'j***@dominio.com',
  int? attempts,
}) => DocumentTrackingEvent(
  type: DocumentTrackingType.receiverNotice,
  state: state,
  at: state == DocumentTrackingState.pending ? null : _at,
  destination: to,
  attempts: attempts,
);

DocumentTracking _tracking(List<DocumentTrackingEvent> events) =>
    DocumentTracking(documentId: 'doc-1', events: events);

DocumentDetail _detail({
  FiscalDocument? document,
  bool received = false,
}) => DocumentDetail(
  document: document ?? fullDoc(),
  received: received,
  accountName: 'EDITORIAL CARABOBO C.A.',
);

void main() {
  group('receiverNoticeOf', () {
    ReceiverNotice? of(DocumentTrackingEvent e, {String noun = 'la factura'}) =>
        receiverNoticeOf(_tracking([_issued(), e]), noun: noun);

    test('sent shows the masked e-mail', () {
      final n = of(_notice(DocumentTrackingState.sent))!;
      expect(n.tone, ReceiverNoticeTone.success);
      expect(n.text, 'Enviada al correo del receptor j***@dominio.com');
    });

    test('pending says it is being sent', () {
      final n = of(_notice(DocumentTrackingState.pending))!;
      expect(n.tone, ReceiverNoticeTone.info);
      expect(n.text, 'Enviando aviso al receptor…');
    });

    test('no e-mail is not an error and names the document', () {
      final n = of(
        _notice(DocumentTrackingState.noEmail, to: null),
        noun: 'la nota de crédito',
      )!;
      expect(n.tone, ReceiverNoticeTone.info);
      expect(
        n.text,
        'El receptor no tiene correo registrado: verá la nota de crédito en '
        'sus recibidas',
      );
    });

    test('failed is a warning', () {
      final n = of(_notice(DocumentTrackingState.failed, attempts: 5))!;
      expect(n.tone, ReceiverNoticeTone.warning);
      expect(
        n.text,
        'No se pudo avisar por correo; el receptor verá la factura en sus '
        'recibidas',
      );
    });

    test('nothing without the event, without tracking or unknown state', () {
      expect(receiverNoticeOf(_tracking([_issued()])), isNull);
      expect(receiverNoticeOf(null), isNull);
      expect(of(_notice(DocumentTrackingState.unknown)), isNull);
    });
  });

  test('documentNounOf names the document with its article', () {
    expect(documentNounOf(FiscalDocumentType.invoice), 'la factura');
    expect(documentNounOf(FiscalDocumentType.debitNote), 'la nota de débito');
  });

  test('isReceiverNoticePending only looks at the notice', () {
    expect(
      isReceiverNoticePending(
        _tracking([_notice(DocumentTrackingState.pending)]),
      ),
      isTrue,
    );
    expect(
      isReceiverNoticePending(
        _tracking([
          _notice(DocumentTrackingState.sent),
          const DocumentTrackingEvent(
            type: DocumentTrackingType.vatWithholding,
            state: DocumentTrackingState.pending,
          ),
        ]),
      ),
      isFalse,
    );
    expect(isReceiverNoticePending(null), isFalse);
  });

  group('trackingEventsWith', () {
    test('without tracking keeps the steps deduced from the document', () {
      final detail = _detail();
      expect(
        trackingEventsWith(detail, null).map((e) => e.title),
        trackingEvents(detail).map((e) => e.title),
      );
      expect(
        trackingEventsWith(detail, _tracking(const [])).map((e) => e.title),
        trackingEvents(detail).map((e) => e.title),
      );
    });

    test('issued, notice and withholding come from the core, in order', () {
      final events = trackingEventsWith(
        _detail(),
        _tracking([
          _issued(),
          _notice(DocumentTrackingState.sent),
          DocumentTrackingEvent(
            type: DocumentTrackingType.vatWithholding,
            state: DocumentTrackingState.withheld,
            at: _at,
            voucherId: 'ret-9',
            voucherNumber: '20261200000009',
          ),
        ]),
      );

      expect(events.map((e) => e.title), [
        'Factura firmada y emitida',
        'Aviso enviado al receptor',
        'Comprobante de retención emitido',
      ]);
      expect(
        events[0].detail,
        'Nº de control 00000086 · 11/12/2026, 09:15 a. m.',
      );
      expect(
        events[1].detail,
        'Al correo j***@dominio.com · 11/12/2026, 09:15 a. m.',
      );
      expect(events[2].detail, 'Nº 20261200000009 · 11/12/2026, 09:15 a. m.');
      expect(events[2].voucherId, 'ret-9');
      expect(events.every((e) => e.done), isTrue);
    });

    test('a pending notice is pending, with its attempts', () {
      final step = trackingEventsWith(
        _detail(),
        _tracking([
          _issued(),
          _notice(DocumentTrackingState.pending, attempts: 2),
        ]),
      )[1];

      expect(step.title, 'Enviando aviso al receptor');
      expect(
        step.detail,
        'Al correo j***@dominio.com · 2 intentos. Puede tardar unos minutos.',
      );
      expect(step.done, isFalse);
      expect(step.failed, isFalse);
    });

    test('a failed notice is marked as failed', () {
      final step = trackingEventsWith(
        _detail(),
        _tracking([_issued(), _notice(DocumentTrackingState.failed)]),
      )[1];

      expect(step.title, 'No se pudo avisar por correo');
      expect(step.failed, isTrue);
    });

    test('no e-mail is done, not an error', () {
      final step = trackingEventsWith(
        _detail(),
        _tracking([
          _issued(),
          _notice(DocumentTrackingState.noEmail, to: null),
        ]),
      )[1];

      expect(step.title, 'Sin aviso por correo');
      expect(step.done, isTrue);
      expect(step.failed, isFalse);
    });

    test('a pending withholding speaks to the issuer or to the agent', () {
      final tracking = _tracking([
        _issued(),
        const DocumentTrackingEvent(
          type: DocumentTrackingType.vatWithholding,
          state: DocumentTrackingState.pending,
        ),
      ]);

      final issuer = trackingEventsWith(_detail(), tracking).last;
      final agent = trackingEventsWith(
        _detail(received: true),
        tracking,
      ).last;

      expect(issuer.title, 'Retención de IVA pendiente');
      expect(issuer.done, isFalse);
      expect(agent.title, 'Falta la retención del IVA');
    });

    test('an annulled invoice keeps the annulment and drops withholding', () {
      final events = trackingEventsWith(
        _detail(document: fullDoc(status: FiscalDocumentStatus.annulled)),
        _tracking([
          _issued(),
          _notice(DocumentTrackingState.sent),
          const DocumentTrackingEvent(
            type: DocumentTrackingType.vatWithholding,
            state: DocumentTrackingState.pending,
          ),
        ]),
      );

      expect(events.map((e) => e.title), [
        'Factura firmada y emitida',
        'Aviso enviado al receptor',
        'Anulada por el emisor',
      ]);
    });

    test('a proforma ignores the tracking', () {
      final detail = _detail(
        document: fullDoc(type: FiscalDocumentType.proforma),
      );

      expect(
        trackingEventsWith(detail, _tracking([_issued()])).first.title,
        'Proforma firmada',
      );
    });
  });
}
