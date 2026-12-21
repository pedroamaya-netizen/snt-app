import 'package:flutter/foundation.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/presentation/home_dashboard.dart';

/// Un perfil de la hoja «Cambiar de perfil».
@immutable
class ProfileSelectorEntry {
  /// Crea el perfil.
  const ProfileSelectorEntry({
    required this.target,
    required this.name,
    required this.rif,
    required this.detail,
    required this.isActive,
  });

  /// A donde lleva elegirlo.
  final ActiveProfile target;

  /// Nombre o razon social.
  final String name;

  /// RIF formateado. Solo se ve cuando se lo busca.
  final String rif;

  /// Linea gris: el rol («Accionista») o «Perfil personal». Sin el RIF
  /// (diseño del 21/11).
  final String detail;

  /// `true` si es el perfil en uso.
  final bool isActive;

  /// `true` si es una empresa.
  bool get isCompany => target is CompanyProfileSelection;
}

/// Lo que muestra la hoja «Cambiar de perfil».
@immutable
class ProfileSelectorViewData {
  /// Crea los datos.
  const ProfileSelectorViewData({
    required this.person,
    required this.companies,
  });

  /// El perfil personal, o `null` si la sesion es la de la propia empresa.
  final ProfileSelectorEntry? person;

  /// Las empresas, en orden.
  final List<ProfileSelectorEntry> companies;
}

/// La linea del perfil personal.
const personalProfileLabel = 'Perfil personal';

/// Arma la hoja con los datos reales del Inicio.
///
/// Solo hay empresas reales: las de `/me` y, en la cuenta propia de una
/// empresa o tras un cambio desde otra, la cuenta a la que se vuelve. La
/// persona se ofrece si la sesion es de una persona o viene de una.
ProfileSelectorViewData profileSelectorData(
  HomeDashboard data,
  SessionLinks links,
  ActiveProfile active,
) {
  bool isActive(ActiveProfile target) => switch ((target, active)) {
    (PersonalProfile(), PersonalProfile()) => true,
    (
      CompanyProfileSelection(rif: final a),
      CompanyProfileSelection(rif: final b),
    ) =>
      rawRif(a) == rawRif(b),
    _ => false,
  };

  ProfileSelectorEntry company(LinkedCompany c) {
    final target = CompanyProfileSelection(c.rif);
    return ProfileSelectorEntry(
      target: target,
      name: c.legalName,
      rif: formatRif(c.rif),
      detail: c.personRole.trim(),
      isActive: isActive(target),
    );
  }

  switch (data) {
    case PersonalHomeData(:final data):
      return ProfileSelectorViewData(
        person: ProfileSelectorEntry(
          target: const PersonalProfile(),
          name: data.fullName,
          rif: data.taxId,
          detail: personalProfileLabel,
          isActive: isActive(const PersonalProfile()),
        ),
        companies: [for (final c in data.companies) company(c)],
      );
    case CompanyHomeData(:final data, :final companies, :final personFullName):
      final origin = links.origin;
      // La cuenta a la que se vuelve: la propia empresa si no hubo cambio, o
      // la empresa de origen.
      final home = origin == null
          ? LinkedCompany(
              rif: data.rif,
              legalName: data.legalName,
              status: '',
              personRole: 'Cuenta principal',
            )
          : origin.isLegalEntity && origin.rif != null
          ? LinkedCompany(
              rif: formatRif(origin.rif!),
              legalName: origin.label,
              status: 'Activa',
              personRole: 'Cuenta principal',
            )
          : null;
      final person = origin != null && !origin.isLegalEntity
          ? ProfileSelectorEntry(
              target: const PersonalProfile(),
              name: personFullName ?? origin.label,
              rif: switch (origin.rif) {
                final rif? => formatRif(rif),
                null => '',
              },
              detail: personalProfileLabel,
              isActive: false,
            )
          : null;
      return ProfileSelectorViewData(
        person: person,
        companies: [
          if (home != null) company(home),
          for (final c in companies)
            if (home == null || rawRif(c.rif) != rawRif(home.rif)) company(c),
        ],
      );
  }
}
