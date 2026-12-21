import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';

import '../../../support/fiscal_documents.dart';
import '../withholding_test_support.dart';

void main() {
  group('withholdingSigningIntent', () {
    test('arma las cuatro lineas del core sin salto final', () {
      expect(
        withholdingSigningIntent(
          documentId: 'doc-1',
          percentage: 100,
          idempotencyKey: 'k-1',
        ),
        'RETENCION_IVA\ndocumento=doc-1\nporcentaje=100\nllave=k-1',
      );
    });

    test('sin porcentaje deja la linea vacia', () {
      expect(
        withholdingSigningIntent(
          documentId: 'doc-1',
          percentage: null,
          idempotencyKey: 'k-1',
        ),
        'RETENCION_IVA\ndocumento=doc-1\nporcentaje=\nllave=k-1',
      );
    });
  });

  group('plazo del comprobante (18/12)', () {
    String until(String day) => formatShortDate(
      withholdingDeadline(parseCaracasDay(day)),
    );

    test('are 2 business days after the end of the fortnight', () {
      // 2a quincena de octubre: fin sabado 31 -> lunes 2 y martes 3.
      expect(until('2026-10-28'), '03/11/2026');
      // 1a quincena: fin jueves 15 -> viernes 16 y lunes 19.
      expect(until('2026-10-10'), '19/10/2026');
      expect(until('2026-10-15'), '19/10/2026');
      expect(until('2026-10-16'), '03/11/2026');
    });

    test('cross the year and skip weekends', () {
      // Fin jueves 31 de diciembre -> viernes 1 y lunes 4.
      expect(until('2026-12-16'), '04/01/2027');
      // Fin domingo 15 de febrero -> lunes 16 y martes 17.
      expect(until('2026-02-10'), '17/02/2026');
    });

    test('it is late only after the deadline day, in Caracas time', () {
      final deadline = withholdingDeadline(parseCaracasDay('2026-10-28'));

      expect(
        withholdingOverdue(deadline, parseCaracasDay('2026-11-03')),
        isFalse,
      );
      expect(
        withholdingOverdue(
          deadline,
          DateTime.parse('2026-11-03T23:30:00-04:00'),
        ),
        isFalse,
      );
      expect(
        withholdingOverdue(deadline, parseCaracasDay('2026-11-04')),
        isTrue,
      );
    });

    test('the notice says until when and flags the late ones', () {
      final onTime = withholdingDeadlineNotice(
        parseCaracasDay('2026-10-28'),
        parseCaracasDay('2026-11-02'),
      );
      final late = withholdingDeadlineNotice(
        parseCaracasDay('2026-10-28'),
        parseCaracasDay('2026-11-05'),
      );

      expect(onTime.late, isFalse);
      expect(onTime.text, contains('hasta el 03/11/2026'));
      expect(late.late, isTrue);
      expect(late.text, contains('era hasta el 03/11/2026'));
    });
  });

  group('porcentajes', () {
    test('en factura se puede subir a 100; en nota no se elige', () {
      expect(withholdingPercentageChoices(FiscalDocumentType.invoice), [
        null,
        100,
      ]);
      expect(withholdingPercentageChoices(FiscalDocumentType.creditNote), [
        null,
      ]);
      expect(withholdingPercentageChoices(FiscalDocumentType.debitNote), [
        null,
      ]);
    });

    test('los textos distinguen factura y nota', () {
      expect(withholdingPercentageLabel(100, note: false), 'Retener el 100 %');
      expect(
        withholdingPercentageLabel(null, note: true),
        'El de la factura que ajusta',
      );
      expect(withholdingPercentageLabel(null, note: false), contains('75 %'));
    });
  });

  group('mensajes', () {
    test('solo bloquean los estados que no se pueden emitir', () {
      expect(withholdingBlockedMessage(WithholdingStatus.pending), isNull);
      expect(withholdingBlockedMessage(WithholdingStatus.issued), isNull);
      expect(
        withholdingBlockedMessage(WithholdingStatus.notApplicable),
        isNotNull,
      );
      expect(
        withholdingBlockedMessage(WithholdingStatus.awaitingInvoice),
        contains('factura'),
      );
    });

    test('los codigos del core tienen texto propio; el resto, el detail', () {
      expect(
        withholdingFailureMessage(
          const ValidationFailure(message: 'x', code: 'FACTURA_SIN_RETENCION'),
        ),
        withholdingBlockedMessage(WithholdingStatus.awaitingInvoice),
      );
      expect(
        withholdingFailureMessage(
          const ValidationFailure(message: 'x', code: notWithholdingAgentCode),
        ),
        notWithholdingAgentMessage,
      );
      expect(
        withholdingFailureMessage(
          const ValidationFailure(message: 'x', code: 'CERTIFICADO_REQUERIDO'),
        ),
        contains('certificado'),
      );
      expect(
        withholdingFailureMessage(
          const ValidationFailure(message: 'Detalle del core.', code: 'OTRO'),
        ),
        'Detalle del core.',
      );
    });

    test('la respuesta del core dice si es agente', () {
      expect(withholdingAgentFrom(const Success<Object?>(null)), isTrue);
      expect(
        withholdingAgentFrom(
          const Error<Object?>(
            ValidationFailure(message: 'x', code: notWithholdingAgentCode),
          ),
        ),
        isFalse,
      );
      expect(
        withholdingAgentFrom(const Error<Object?>(NetworkFailure())),
        isNull,
      );
    });
  });

  group('pendingWithholdings', () {
    test('primero los listos, cada grupo del mas antiguo al mas nuevo', () {
      final received = [
        fiscalDoc(id: 'new', issuedAt: '2026-12-05T10:00:00-04:00'),
        fiscalDoc(id: 'old', issuedAt: '2026-12-01T10:00:00-04:00'),
        fiscalDoc(
          id: 'note',
          type: FiscalDocumentType.creditNote,
          issuedAt: '2026-11-01T10:00:00-04:00',
        ),
        fiscalDoc(id: 'done'),
      ];
      final states = [
        withholdingState('new', WithholdingStatus.pending),
        withholdingState('note', WithholdingStatus.awaitingInvoice),
        withholdingState('old', WithholdingStatus.pending),
        withholdingState('done', WithholdingStatus.issued),
        withholdingState('missing', WithholdingStatus.pending),
      ];

      final pending = pendingWithholdings(states, received);

      expect(pending.map((p) => p.document.id), ['old', 'new', 'note']);
      expect(pending.map((p) => p.ready), [true, true, false]);
    });
  });

  group('cruces y formatos', () {
    test('busca el estado y el comprobante de un documento', () {
      final states = [withholdingState('a', WithholdingStatus.issued)];
      expect(withholdingStateOf(states, 'a')?.status, WithholdingStatus.issued);
      expect(withholdingStateOf(states, 'b'), isNull);

      final vouchers = [sampleWithholdingVoucher(documentId: 'a')];
      expect(voucherForDocument(vouchers, 'a'), same(vouchers.single));
      expect(voucherForDocument(vouchers, 'b'), isNull);
    });

    test('todo salvo la proforma puede llevar comprobante', () {
      expect(withholdableType(FiscalDocumentType.invoice), isTrue);
      expect(withholdableType(FiscalDocumentType.creditNote), isTrue);
      expect(withholdableType(FiscalDocumentType.proforma), isFalse);
    });

    test('el porcentaje de la alicuota no muestra decimales de sobra', () {
      expect(formatRatePercent(16), '16 %');
      expect(formatRatePercent(12.5), '12,50 %');
    });

    test('los nombres de archivo llevan el numero o el mes', () {
      final voucher = sampleWithholdingVoucher(number: '20261200000007');
      expect(
        withholdingPdfFileName(voucher),
        'comprobante-retencion-20261200000007.pdf',
      );
      expect(
        withholdingXmlFileName(voucher),
        'comprobante-retencion-20261200000007.xml',
      );
      expect(form35FallbackFileName('202612', null), 'retenciones-202612.txt');
      expect(
        form35FallbackFileName('202612', Fortnight.second),
        'retenciones-202612-q2.txt',
      );
    });

    test('el periodo fiscal sale del numero del comprobante', () {
      expect(
        withholdingFiscalPeriod(sampleWithholdingVoucher()),
        'Diciembre 2026',
      );
      expect(
        withholdingFiscalPeriod(sampleWithholdingVoucher(number: 'X-1')),
        'Diciembre 2026',
      );
    });
  });
}
