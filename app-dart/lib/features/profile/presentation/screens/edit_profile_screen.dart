import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/phone_mask_formatter.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/widgets/profile_avatar.dart';

/// Editar perfil: el `EditarPerfil` del prototipo v3.
///
/// El correo y los dos telefonos se cambian con un codigo al dato nuevo
/// (`/api/user/contact-change/*`); los muestra [accountContactProvider], la
/// misma fuente que usa ese servicio, y si falla, el perfil (que no tiene el
/// secundario). La foto sigue sin backend.
///
/// Un dato en su ventana de 48 h ([contactChangeAvailabilityProvider]) no se
/// puede tocar y dice desde cuando se podra, asi la persona no pide un codigo
/// que el guardado rechazaria. Mientras la consulta no llega, o si falla, se
/// pueden tocar todos: el guardado tiene la ultima palabra.
class EditProfileScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const EditProfileScreen({
    super.key,
    this.onBack,
    this.onEditEmail,
    this.onEditPhone,
    this.onEditSecondaryPhone,
    this.errorMessage,
    this.now = DateTime.now,
  });

  /// Vuelve a Perfil.
  final VoidCallback? onBack;

  /// Abre el cambio de correo.
  final VoidCallback? onEditEmail;

  /// Abre el cambio de telefono principal.
  final VoidCallback? onEditPhone;

  /// Abre el cambio de telefono secundario.
  final VoidCallback? onEditSecondaryPhone;

  /// Por que no se pudo guardar el ultimo cambio (ventana de 48 h, dato de
  /// otro contribuyente, cuenta sin direccion). Los errores van en linea:
  /// el aviso emergente es solo para exitos.
  final String? errorMessage;

  /// De donde sale "ahora" para saber si una ventana ya vencio. Los tests lo
  /// fijan.
  final DateTime Function() now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final contact = ref.watch(accountContactProvider).value;
    final availability =
        ref.watch(contactChangeAvailabilityProvider).value ??
        ContactChangeAvailability.open;
    DateTime? lockedUntil(ContactKind kind) => switch (availability.retryAt(
      kind,
    )) {
      final at? when at.isAfter(now()) => at,
      _ => null,
    };

    return InternalScaffold(
      title: 'Editar perfil',
      onBack: onBack,
      children: switch (profile) {
        AsyncLoading() => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          ),
        ],
        AsyncError(:final error) => [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar tu perfil',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            label: 'Reintentar',
            onPressed: () => ref.invalidate(profileProvider),
          ),
        ],
        AsyncData(:final value) => _body(value, contact, lockedUntil),
      },
    );
  }

  List<Widget> _body(
    UserProfile profile,
    AccountContact? contact,
    DateTime? Function(ContactKind kind) lockedUntil,
  ) {
    final rows = [
      (
        kind: ContactKind.email,
        key: 'edit_profile_email',
        icon: LucideIcons.mail,
        title: 'Correo',
        value: contact?.email ?? profile.email,
        onTap: onEditEmail,
      ),
      (
        kind: ContactKind.phone,
        key: 'edit_profile_phone',
        icon: LucideIcons.phone,
        title: 'Teléfono principal',
        value: _phone(contact?.primaryPhone) ?? profile.phone,
        onTap: onEditPhone,
      ),
      (
        kind: ContactKind.secondaryPhone,
        key: 'edit_profile_secondary_phone',
        icon: LucideIcons.phone,
        title: 'Teléfono secundario',
        // Sin `contact/me` no se sabe si tiene uno: no se afirma que no.
        value: contact == null
            ? null
            : _phone(contact.secondaryPhone) ?? TaxpayerFormat.notRegistered,
        onTap: onEditSecondaryPhone,
      ),
    ];

    return [
      if (errorMessage case final message?)
        InfoBanner.error(
          key: const Key('edit_profile_error'),
          message: message,
        ),
      AppCard(
        child: Row(
          children: [
            ProfileAvatar(initials: profile.initials, size: 64),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(profile.fullName, style: AppTypography.emptyTitle),
            ),
          ],
        ),
      ),
      TabSection(
        title: 'Contacto',
        child: GroupedList(
          rows: [
            for (final row in rows)
              ListRow(
                key: Key(row.key),
                icon: row.icon,
                title: row.title,
                description: row.value,
                onTap: lockedUntil(row.kind) == null ? row.onTap : null,
              ),
          ],
        ),
      ),
      for (final row in rows)
        if (lockedUntil(row.kind) case final until?)
          InfoBanner.info(
            key: Key('${row.key}_locked'),
            message: lockedMessage(row.title.toLowerCase(), until),
          ),
      const InfoBanner.info(
        message:
            'El nombre, la cédula y el RIF vienen del SAIME y del SENIAT; no '
            'se cambian desde aquí.',
      ),
    ];
  }

  /// Por que [field] no se puede tocar y desde cuando se podra.
  static String lockedMessage(String field, DateTime until) =>
      'Cambiaste datos hace poco. Podrás cambiar tu $field desde el '
      '${caracasDateTime(until)}.';

  /// El telefono de `contact/me` (`+58414...`) como lo escribe la persona:
  /// `0414 123 4567`. Un fijo u otro formato queda como vino.
  static String? _phone(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final national = nationalPhone(raw);
    return national.length == 11 && national.startsWith('0')
        ? PhoneMaskFormatter.mask(national)
        : raw;
  }
}
