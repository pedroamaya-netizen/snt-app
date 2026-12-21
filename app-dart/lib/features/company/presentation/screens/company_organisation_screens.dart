import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';
import 'package:seniat/features/company/domain/entities/corporate_record.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/widgets/company_scaffold.dart';

enum _StructureTab {
  shareholders('Accionistas'),
  representatives('Representantes'),
  beneficiaries('Beneficiarios');

  const _StructureTab(this.label);

  final String label;
}

/// Estructura de la empresa: la `EstructuraEmpresaActiva` del prototipo v3.
///
/// Desde T4 (2026-12-07) la pestaña Accionistas lee el SAREN
/// (`companies/me/shareholders`): las personas vinculadas con su relacion, y
/// la participacion cuando el SAREN la informe. El representante legal sigue
/// saliendo del padron (`profile/me`). Nadie informa los beneficiarios
/// finales ni si la persona tiene cuenta en la app: la pestaña de
/// beneficiarios lo dice en vez de inventarlos.
class CompanyStructureScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CompanyStructureScreen({super.key, this.onBack});

  /// Vuelve al menu.
  final VoidCallback? onBack;

  @override
  ConsumerState<CompanyStructureScreen> createState() =>
      _CompanyStructureScreenState();
}

class _CompanyStructureScreenState
    extends ConsumerState<CompanyStructureScreen> {
  _StructureTab _tab = _StructureTab.shareholders;

  @override
  Widget build(BuildContext context) {
    return CompanyScaffold(
      title: 'Estructura de la empresa',
      onBack: widget.onBack,
      childrenBuilder: (context, _) => [
        SegmentedChoice<_StructureTab>(
          options: [
            for (final tab in _StructureTab.values) (tab, tab.label),
          ],
          selected: _tab,
          keyOf: (tab) => 'company_tab_${tab.name}',
          onSelected: (tab) => setState(() => _tab = tab),
        ),
        ...switch (_tab) {
          _StructureTab.shareholders => _shareholders(),
          _StructureTab.representatives => _representatives(),
          // Los beneficiarios no dependen de ninguna carga: no hay de donde
          // leerlos.
          _StructureTab.beneficiaries => const [
            EmptyStateView(
              key: Key('company_beneficiaries_unavailable'),
              icon: LucideIcons.shieldCheck,
              iconColor: AppColors.textSecondary,
              title: 'Beneficiarios finales',
              message: 'Esta información todavía no está disponible en la app.',
            ),
          ],
        },
      ],
    );
  }

  List<Widget> _shareholders() {
    final shareholders = ref.watch(companyShareholdersProvider);
    // `hasError` va primero: con un error, `value` conserva el dato anterior.
    if (shareholders.hasError) {
      return _error(
        shareholders.error!,
        () => ref.invalidate(companyShareholdersProvider),
      );
    }
    final value = shareholders.value;
    if (value == null) return const [SeniatLoadingView()];
    if (!value.inRegistry) {
      return const [
        EmptyStateView(
          key: Key('company_shareholders_not_in_saren'),
          icon: LucideIcons.users,
          iconColor: AppColors.textSecondary,
          title: 'La empresa no aparece en el SAREN',
          message:
              'Los accionistas salen del registro mercantil, y esta empresa '
              'no aparece registrada allí.',
        ),
      ];
    }
    if (value.people.isEmpty) {
      return const [
        EmptyStateView(
          icon: LucideIcons.users,
          iconColor: AppColors.textSecondary,
          title: 'Sin accionistas registrados',
          message:
              'El SAREN no tiene accionistas ni directivos registrados para '
              'esta empresa.',
        ),
      ];
    }
    return [
      GroupedList(
        rows: [
          for (final (index, person) in value.people.indexed)
            _PersonRow(key: Key('company_relation_$index'), person: person),
        ],
      ),
    ];
  }

  List<Widget> _representatives() {
    final relations = ref.watch(companyRelationsProvider);
    if (relations.hasError) {
      return _error(
        relations.error!,
        () => ref.invalidate(companyRelationsProvider),
      );
    }
    final value = relations.value;
    if (value == null) return const [SeniatLoadingView()];
    return switch (value.legalRepresentative) {
      final representative? => [
        GroupedList(
          rows: [
            _PersonRow(
              key: const Key('company_legal_representative'),
              person: representative,
            ),
          ],
        ),
      ],
      null => const [
        EmptyStateView(
          icon: LucideIcons.user,
          iconColor: AppColors.textSecondary,
          title: 'Sin representante legal registrado',
          message:
              'El SENIAT no tiene un representante legal registrado para '
              'esta empresa.',
        ),
      ],
    };
  }

  List<Widget> _error(Object error, VoidCallback onRetry) => [
    EmptyStateView(
      icon: LucideIcons.users,
      iconColor: AppColors.error,
      title: 'No pudimos cargar la estructura',
      message: failureOf(error).message,
    ),
    AppButton.primary(
      key: const Key('company_structure_retry'),
      label: 'Reintentar',
      onPressed: onRetry,
    ),
  ];
}

/// Una persona relacionada: nombre, documento, su relacion con la empresa y
/// su participacion si se conoce.
class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.person, super.key});

  final CompanyRelatedPerson person;

  @override
  Widget build(BuildContext context) {
    final share = person.shareholding;
    return ListRow(
      icon: LucideIcons.user,
      title: person.name,
      description: [
        person.document,
        person.relation,
        if (share != null) shareholdingLabel(share),
      ].nonNulls.join('. '),
    );
  }
}

/// `25.5` → «25,5 %»: hasta dos decimales, sin ceros de mas.
@visibleForTesting
String shareholdingLabel(num share) {
  final text = share
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceAll('.', ',');
  return '$text %';
}

/// Establecimientos: los `Establecimientos` del prototipo v3.
///
/// La sede y las sucursales salen de las direcciones del padron. El padron no
/// guarda el estado de la cartelera de cada uno, asi que la tarjeta no lo
/// muestra.
class EstablishmentsScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const EstablishmentsScreen({super.key, this.onBack, this.onAdd});

  /// Vuelve al menu.
  final VoidCallback? onBack;

  /// Abre el alta de una sucursal. Sin callback no hay boton.
  final VoidCallback? onAdd;

  void _show(BuildContext context, Establishment establishment) {
    unawaited(
      showAppBottomSheet<void>(
        context,
        title: establishment.name,
        child: DataList(
          rows: [
            ('Dirección', establishment.address),
            ('Tipo', establishment.kind),
            if (establishment.reference case final reference?)
              ('Referencia', reference),
            if (establishment.phone case final phone?) ('Teléfono', phone),
            if (establishment.email case final email?) ('Correo', email),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final establishments = ref.watch(establishmentsProvider);
    // El alta pide `MANAGE_COMPANY_DATA` (T1): sin el permiso no hay boton.
    final canAdd = ref.watch(
      companyCanProvider(CompanyAction.manageCompanyData),
    );
    return CompanyScaffold(
      title: 'Establecimientos',
      onBack: onBack,
      footer: onAdd == null || !canAdd
          ? null
          : AppButton.primary(
              key: const Key('establishments_add'),
              label: 'Agregar sucursal',
              icon: LucideIcons.plus,
              onPressed: onAdd,
            ),
      childrenBuilder: (context, _) => _loaded(context, ref, establishments),
    );
  }

  List<Widget> _loaded(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Establishment>> establishments,
  ) {
    // `hasError` va primero: con un error, `value` conserva el dato anterior.
    if (establishments.hasError) {
      return [
        EmptyStateView(
          icon: LucideIcons.mapPin,
          iconColor: AppColors.error,
          title: 'No pudimos cargar los establecimientos',
          message: failureOf(establishments.error!).message,
        ),
        AppButton.primary(
          key: const Key('establishments_retry'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(establishmentsProvider),
        ),
      ];
    }
    final value = establishments.value;
    if (value == null) return const [SeniatLoadingView()];
    if (value.isEmpty) {
      return const [
        EmptyStateView(
          icon: LucideIcons.mapPin,
          iconColor: AppColors.textSecondary,
          title: 'Sin establecimientos registrados',
          message:
              'El SENIAT no tiene direcciones registradas para esta empresa.',
        ),
      ];
    }
    return [
      for (final establishment in value)
        AppCard(
          key: Key('establishment_${establishment.id}'),
          onTap: () => _show(context, establishment),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: LucideIcons.mapPin),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(establishment.name, style: AppTypography.optionTitle),
                    const SizedBox(height: 2),
                    Text(
                      establishment.address,
                      style: AppTypography.cardDescription,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: StatusTag(
                  label: establishment.kind,
                  tone: establishment.isMain
                      ? StatusTone.info
                      : StatusTone.neutral,
                  dot: false,
                ),
              ),
            ],
          ),
        ),
    ];
  }
}

/// Lo que dice una fila cuyo dato el padron no tiene.
const corporateRecordUnavailable = 'No disponible';

/// Expediente societario: el `ExpedienteSocietario` del prototipo v3, con
/// `GET companies/me/corporate-record` (2026-11-17).
///
/// Solo la pestaña «Datos SAREN»: los documentos salieron del diseño el
/// 05/11, y el historial y los recuadros de resumen no tienen endpoint.
/// Decision de Ezequiel (2026-11-17): se ocultan, igual que las filas que el
/// servicio no da (domicilio registral, capital social y pagado, ultima
/// actualizacion). Sin segmento: con una sola opcion no elige nada.
class CorporateFileScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const CorporateFileScreen({super.key, this.onBack});

  /// Vuelve al menu.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final record = ref.watch(corporateRecordProvider);
    return CompanyScaffold(
      // «Mi expediente», como en el diseño del 21/11 (PJ-57).
      title: 'Mi expediente',
      onBack: onBack,
      childrenBuilder: (context, _) => _content(ref, record),
    );
  }

  List<Widget> _content(WidgetRef ref, AsyncValue<CorporateRecord> record) {
    // `hasError` va primero: con un error, `value` conserva el dato anterior.
    if (record.hasError) {
      final failure = failureOf(record.error!);
      // El 403 y el 404 no cambian por reintentar: el texto del servicio ya
      // dice que hacer (entrar a la empresa desde su cuenta).
      final retry =
          failure is! UnauthorizedFailure && failure is! NotFoundFailure;
      return [
        EmptyStateView(
          key: const Key('corporate_record_error'),
          icon: LucideIcons.fileText,
          iconColor: AppColors.error,
          title: 'No pudimos cargar el expediente',
          message: failure.message,
        ),
        if (retry)
          AppButton.primary(
            key: const Key('corporate_record_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(corporateRecordProvider),
          ),
      ];
    }
    final value = record.value;
    if (value == null) return const [SeniatLoadingView()];

    String show(String? text) => text ?? corporateRecordUnavailable;
    return [
      TabSection(
        title: 'Identificación registral',
        child: DataList(
          rows: [
            ('Denominación social', show(value.legalName)),
            ('RIF jurídico', show(value.taxId)),
            ('Tipo de sociedad', show(value.companyType)),
            ('Registro mercantil', show(value.registryOffice)),
            ('Tomo y número', show(value.volumeAndNumber)),
            ('Fecha de inscripción', show(value.registeredOn)),
          ],
        ),
      ),
      TabSection(
        title: 'Domicilio y actividad',
        child: DataList(
          rows: [
            ('Domicilio fiscal', show(value.fiscalAddress)),
            ('Actividad principal', show(value.mainActivity)),
            ('Ejercicio fiscal', show(value.fiscalYear)),
            ('Oficina SENIAT', show(value.adscriptionOffice)),
          ],
        ),
      ),
      TabSection(
        title: 'Capital social',
        child: DataList(
          rows: [('Capital suscrito', show(value.subscribedCapital))],
        ),
      ),
    ];
  }
}
