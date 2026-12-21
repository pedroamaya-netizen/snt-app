import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/format/search_text.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_invitations.dart';
import 'package:seniat/core/profile/company_requests_actions.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/company_list.dart';
import 'package:seniat/core/widgets/company_row.dart';
import 'package:seniat/core/widgets/search_filters.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/home/presentation/home_notifier.dart';
import 'package:seniat/features/home/presentation/profile_selector_view_data.dart';

/// Desde cuantas empresas aparece el buscador.
const _searchFrom = 6;

/// Desde cuantas el foco va al buscador al abrir.
const _focusFrom = 11;

/// Abre «Cambiar de perfil»: la `HojaCambiarPerfil` del diseño del 21/11.
///
/// Es **solo una hoja**: la pantalla completa «Seleccionar perfil» se elimino
/// (DECISIONES §4). Arriba, fijos, el perfil personal y, con 6 o mas
/// empresas, el buscador; en medio, la lista, que crece con la cantidad; al
/// pie, **Solicitudes e invitaciones** y **Vincular otra empresa**, en
/// cualquier perfil.
///
/// Tocar un perfil cierra la hoja y pide el cambio a
/// `profileSwitchProvider`, que muestra «Cambiando a…». Al abrirse vuelve a
/// pedir las solicitudes y las invitaciones, para el contador.
Future<void> showProfileSwitchSheet(
  BuildContext context, {
  required VoidCallback onRequests,
  required VoidCallback onLinkCompany,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  unawaited(container.read(pendingCompanyRequestsProvider.notifier).refresh());
  unawaited(container.read(companyInvitationsProvider.notifier).refresh());

  final query = ValueNotifier('');
  // La hoja vive en el navegador raiz (showAppBottomSheet).
  final navigator = Navigator.of(context, rootNavigator: true);
  void then(VoidCallback action) {
    navigator.pop();
    action();
  }

  try {
    await showAppBottomSheet<void>(
      context,
      title: 'Cambiar de perfil',
      fixedHeight: true,
      scrollable: true,
      heightFactor: 0.9,
      header: _Header(query: query, onChoose: then),
      footer: CompanyRequestsActions(
        keyPrefix: 'profile_sheet',
        onRequests: () => then(onRequests),
        onLinkCompany: () => then(onLinkCompany),
      ),
      child: _Body(
        query: query,
        onChoose: then,
        onLinkCompany: () => then(onLinkCompany),
      ),
    );
  } finally {
    query.dispose();
  }
}

/// Lo que muestra la hoja, o `null` mientras el Inicio carga.
AsyncValue<ProfileSelectorViewData> _watchData(WidgetRef ref) => ref
    .watch(homeProvider)
    .whenData(
      (home) => profileSelectorData(
        home,
        ref.watch(sessionLinksProvider),
        ref.watch(activeProfileProvider),
      ),
    );

/// Elige un perfil: el que ya esta en uso solo cierra la hoja.
void _choose(
  WidgetRef ref,
  ProfileSelectorEntry entry,
  void Function(VoidCallback) then,
) => then(() {
  if (entry.isActive) return;
  unawaited(ref.read(profileSwitchProvider.notifier).select(entry.target));
});

/// Lo fijo de arriba: el perfil personal y el buscador.
class _Header extends ConsumerStatefulWidget {
  const _Header({required this.query, required this.onChoose});

  final ValueNotifier<String> query;
  final void Function(VoidCallback) onChoose;

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  Timer? _focusLater;

  @override
  void initState() {
    super.initState();
    // Con mas de 10 empresas el foco va al buscador, pero cuando la hoja ya
    // subio: si no, la animacion salta.
    _focusLater = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final count = _watchData(ref).value?.companies.length ?? 0;
      if (count >= _focusFrom) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusLater?.cancel();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _watchData(ref).value;
    if (data == null) return const SizedBox.shrink();
    final person = data.person;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (person != null)
          CompanyGroupCard(
            rows: [
              CompanyRow(
                key: const Key('profile_sheet_personal'),
                name: person.name,
                rif: person.rif,
                detail: person.detail,
                inUse: person.isActive,
                isPerson: true,
                onTap: () => _choose(ref, person, widget.onChoose),
              ),
            ],
          ),
        if (data.companies.length >= _searchFrom) ...[
          if (person != null) const SizedBox(height: AppSpacing.sm),
          AppSearchBar(
            controller: _search,
            focusNode: _focus,
            onChanged: (text) => widget.query.value = text,
            fieldKey: 'profile_sheet_search',
            hint: 'Busca por nombre o RIF',
          ),
        ],
      ],
    );
  }
}

/// La lista: una fila, una lista compacta o «Todas» por orden alfabetico,
/// con titulos por letra desde 20 empresas. Se construye a demanda, asi que
/// cientos de empresas no pesan.
class _Body extends ConsumerWidget {
  const _Body({
    required this.query,
    required this.onChoose,
    required this.onLinkCompany,
  });

  final ValueNotifier<String> query;
  final void Function(VoidCallback) onChoose;
  final VoidCallback onLinkCompany;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (_watchData(ref)) {
      AsyncData(:final value) => ValueListenableBuilder<String>(
        valueListenable: query,
        builder: (context, text, _) => _list(ref, value.companies, text.trim()),
      ),
      AsyncError(:final error) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          failureOf(error).message,
          style: AppTypography.cardDescription,
        ),
      ),
      _ => const Center(child: SeniatLoader(width: 64)),
    };
  }

  Widget _list(
    WidgetRef ref,
    List<ProfileSelectorEntry> companies,
    String text,
  ) {
    Widget row(ProfileSelectorEntry entry) => CompanyRow(
      key: Key('profile_sheet_company_${entry.rif}'),
      name: entry.name,
      rif: entry.rif,
      detail: entry.detail,
      inUse: entry.isActive,
      query: text,
      onTap: () => _choose(ref, entry, onChoose),
    );

    final count = companies.length;
    final slivers = <Widget>[];
    if (text.isNotEmpty) {
      final found = _sorted([
        for (final entry in companies)
          if (findInText(entry.name, text) != null ||
              findInText(entry.rif, text, ignoreDashes: true) != null)
            entry,
      ]);
      if (found.isEmpty) {
        slivers.add(
          SliverToBoxAdapter(
            child: CompanyNoResults(
              key: const Key('profile_sheet_no_results'),
              linkLabel: 'Vincular otra empresa',
              linkKey: const Key('profile_sheet_no_results_link'),
              onLink: onLinkCompany,
            ),
          ),
        );
      } else {
        slivers.addAll(
          companyGroupSlivers('Resultados (${found.length})', found, row),
        );
      }
    } else if (count == 0) {
      // Sin empresas: solo el perfil personal de arriba y las acciones del
      // pie.
    } else if (count < _searchFrom) {
      slivers.addAll(
        companyGroupSlivers(
          count == 1 ? 'Mi empresa' : 'Mis empresas',
          companies,
          row,
        ),
      );
    } else if (count < companyLettersFrom) {
      slivers.addAll(companyGroupSlivers('Todas', _sorted(companies), row));
    } else {
      slivers
        ..add(const SliverToBoxAdapter(child: CompanyGroupTitle('Todas')))
        ..addAll(
          companyLetterSlivers(_sorted(companies), (e) => e.name, row),
        );
    }

    return CustomScrollView(
      key: const Key('profile_sheet_list'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          sliver: SliverMainAxisGroup(slivers: slivers),
        ),
      ],
    );
  }

  static List<ProfileSelectorEntry> _sorted(List<ProfileSelectorEntry> items) =>
      sortedByName(items, (entry) => entry.name);
}
