import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/presentation/widgets/home_card_notice.dart';

TodayNotice _notice(HomeCard card) =>
    card.toNotice(onDestination: (_) {}, onOpenLink: (_) {});

void main() {
  group('Texto del botón de un aviso', () {
    test('usa el actionLabel del backend', () {
      final notice = _notice(
        HomeCard(
          status: HomeCardStatus.info,
          title: 'Jornada de atención',
          description: 'Atención especial.',
          code: 'NOTICE',
          link: ExternalHomeCardLink(
            Uri.parse('https://seniat.gob.ve/jornada'),
          ),
          actionLabel: 'Conocer más',
        ),
      );

      expect(notice.actionLabel, 'Conocer más');
      expect(notice.onAction, isNotNull);
    });

    test('sin actionLabel pone el de la app según el destino', () {
      final internal = _notice(
        const HomeCard(
          status: HomeCardStatus.due,
          title: 'Pagos sin conciliar',
          description: 'Tienes 1 pago pendiente de conciliar.',
          link: InternalHomeCardLink(
            HomeDestination.accountStatementUnreconciled,
          ),
        ),
      );
      final external = _notice(
        HomeCard(
          status: HomeCardStatus.info,
          title: 'Aviso',
          description: 'Texto',
          link: ExternalHomeCardLink(Uri.parse('https://seniat.gob.ve')),
        ),
      );

      expect(internal.actionLabel, 'Ver estado de cuenta');
      expect(external.actionLabel, 'Ver más');
    });

    test('sin enlace no hay botón aunque llegue un actionLabel', () {
      // Pasa cuando la ruta interna no está en el catálogo de la app: el
      // backend manda el texto, pero no hay a dónde llevar.
      final notice = _notice(
        const HomeCard(
          status: HomeCardStatus.info,
          title: 'Aviso',
          description: 'Texto',
          code: 'NOTICE',
          actionLabel: 'Ir',
        ),
      );

      expect(notice.actionLabel, isNull);
      expect(notice.onAction, isNull);
    });
  });
}
