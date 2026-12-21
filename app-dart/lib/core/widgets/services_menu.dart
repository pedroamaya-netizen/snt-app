import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/tab_title.dart';

/// Una fila de un menu de Servicios.
///
/// Sin `destination` se ve deshabilitada y no abre nada: es lo que todavia no
/// tiene backend.
typedef ServicesMenuRow<T> = ({
  AppIconData icon,
  String title,
  String description,
  T? destination,
});

/// Una seccion de un menu de Servicios: su titulo y sus filas.
typedef ServicesMenuSection<T> = ({
  String title,
  List<ServicesMenuRow<T>> rows,
});

/// Raiz de la pestaña Servicios: titulo y secciones de filas.
///
/// La usan la persona (`ServicesScreen`) y la empresa (`CompanyMoreScreen`),
/// que se tienen que ver igual y solo cambian las filas.
class ServicesMenu<T extends Enum> extends StatelessWidget {
  /// Crea el menu.
  const ServicesMenu({
    required this.sections,
    required this.actions,
    required this.onDestination,
    required this.scrollKey,
    required this.rowKeyPrefix,
    super.key,
    this.subtitle,
  });

  /// Linea gris bajo el titulo: en la empresa, «{persona}, {rol}».
  final String? subtitle;

  /// Secciones, en orden.
  final List<ServicesMenuSection<T>> sections;

  /// Campana y avatar del encabezado.
  final List<Widget> actions;

  /// Destino pedido.
  final ValueChanged<T>? onDestination;

  /// Clave del scroll, para los tests.
  final Key scrollKey;

  /// Prefijo de la clave de cada fila. La fila lleva el nombre de su destino,
  /// o su titulo si no tiene.
  final String rowKeyPrefix;

  @override
  Widget build(BuildContext context) {
    return AppTabScaffold(
      scrollKey: scrollKey,
      actions: actions,
      children: [
        // La persona sin bajada (diseno del 12/11); la empresa con quien
        // entro y su rol (diseno del 21/11).
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TabTitle(
              child: Text('Servicios', style: AppTypography.taskTitle),
            ),
            if (subtitle case final text?) ...[
              const SizedBox(height: 2),
              Text(
                text,
                key: const Key('services_subtitle'),
                style: AppTypography.tabSubtitle,
              ),
            ],
          ],
        ),
        for (final section in sections)
          TabSection(
            title: section.title,
            child: GroupedList(
              rows: [
                for (final row in section.rows)
                  ListRow(
                    key: Key(
                      '$rowKeyPrefix${row.destination?.name ?? row.title}',
                    ),
                    icon: row.icon,
                    tone: row.destination == null ? IconTone.neutral : null,
                    title: row.title,
                    description: row.description,
                    onTap: switch ((row.destination, onDestination)) {
                      (final destination?, final open?) => () => open(
                        destination,
                      ),
                      _ => null,
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
