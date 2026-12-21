import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:seniat/core/biometric/biometric_kind.dart';
import 'package:seniat/core/session/login_username.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/dashed_border.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/auth/presentation/widgets/app_version_label.dart';
import 'package:seniat/features/auth/presentation/widgets/unofficial_app_notice.dart';

/// Vista activa del ingreso con el telefono vinculado (Vercel 27/11).
enum LinkedLoginMode {
  /// Vista inicial: marca centrada sobre fondo azul y hoja inferior pegada
  /// al borde con «Ingresar» y los accesos rapidos compactos.
  home,

  /// Subestado «Ingresar como ms*****5»: tarjeta blanca centrada sobre fondo
  /// azul completo con boton circular biometrico, contraseña y «Desvincular
  /// este teléfono» en blanco al pie.
  account,

  /// La misma tarjeta «Ingresar como …» con el campo de contraseña en lugar
  /// del circulo biometrico. El usuario ya es el del telefono vinculado: no
  /// se vuelve al formulario completo.
  password,
}

/// Ingreso con el telefono vinculado (Vercel `login?vinculado=1`, 27/11):
/// fondo azul degradado completo en ambos estados, hoja inferior pegada al
/// borde en la vista inicial y tarjeta centrada en «Ingresar como …».
///
/// Solo dibuja: `LoginScreen` coordina los intentos y reacciona a los
/// callbacks.
class LinkedLoginCard extends StatelessWidget {
  /// Crea la vista del ingreso vinculado.
  const LinkedLoginCard({
    required this.username,
    required this.kind,
    required this.failures,
    required this.offline,
    required this.busy,
    required this.showQuickInvoice,
    required this.onBiometric,
    required this.onPassword,
    required this.onOpenRif,
    required this.onQuickInvoice,
    required this.onUnlink,
    super.key,
    this.mode = LinkedLoginMode.home,
    this.onBackToHome,
    this.errorMessage,
    this.passwordForm,
    this.appVersion,
    this.withBiometrics = true,
    this.blocked = false,
    this.blockedNotice = const UnofficialAppNotice(),
  });

  /// `true` si no se puede iniciar sesion (copia no oficial o entorno que
  /// bloquea): se muestra [blockedNotice] y se apaga el ingreso con huella.
  final bool blocked;

  /// Aviso que explica [blocked]. Por defecto, el de la copia no oficial
  /// ([UnofficialAppNotice]).
  final Widget blockedNotice;

  /// `false` si el telefono quedo vinculado sin biometria («Ahora no», 30/11):
  /// **Ingresar** lleva a la contraseña (con el candado), **Facturar** y
  /// **Mi RIF** tambien la piden, y sin conexion **Mi RIF** se apaga: sin la
  /// biometria no hay con que abrir el RIF guardado.
  final bool withBiometrics;

  /// Version de la app para el pie, en las dos vistas. La lee `LoginScreen`;
  /// con `null` no se muestra (ver [AppVersionLabel]).
  final String? appVersion;

  /// Cuantas biometrias fallaron (Vercel: con 3, pasa a la contraseña).
  static const maxFailures = 3;

  /// Vista actual dentro del ingreso vinculado.
  final LinkedLoginMode mode;

  /// Vuelve desde «Ingresar como …» a la vista inicial vinculada.
  final VoidCallback? onBackToHome;

  /// Mensaje del ultimo fallo biometrico antes de agotar los intentos.
  final String? errorMessage;

  /// Campo de contraseña y boton «Ingresar» del modo
  /// [LinkedLoginMode.password]. Lo arma `LoginScreen`, que es duenia de los
  /// controladores y del envio; la tarjeta solo lo ubica.
  final Widget? passwordForm;

  /// Usuario duenio de la vinculacion (se muestra enmascarado).
  final String username;

  /// «huella» o «rostro», segun la plataforma.
  final BiometricKind kind;

  /// Ventanas biometricas fallidas en este arranque.
  final int failures;

  /// `true` cuando el ultimo intento fallo por red.
  final bool offline;

  /// `true` mientras hay un ingreso en curso.
  final bool busy;

  /// Si la facturacion esta encendida (`AppConfig.invoicingEnabled`).
  ///
  /// En `true`, «Facturar» va primero (izquierda) y «Mi RIF» a la derecha.
  /// En `false`, «Mi RIF» va a la izquierda y «Facturar» a la derecha como
  /// tarjeta deshabilitada «Próximamente».
  final bool showQuickInvoice;

  /// Accion principal con biometria.
  final VoidCallback onBiometric;

  /// Pasa a ingresar con la contraseña ([LinkedLoginMode.password]).
  final VoidCallback onPassword;

  /// Abre Mi RIF desde el ingreso (exige biometria antes de mostrar el QR).
  final VoidCallback onOpenRif;

  /// Abre el ingreso biometrico directo a nueva factura.
  final VoidCallback onQuickInvoice;

  /// Abre la hoja «Desvincular este teléfono».
  final VoidCallback onUnlink;

  AppIconData get _biometricIcon => kind == BiometricKind.face
      ? LucideIcons.scanFace
      : LucideIcons.fingerprint;

  /// Franja «Sin conexión»: sin biometria no hay RIF guardado que ofrecer.
  String get _offlineMessage => withBiometrics
      ? 'Sin conexión. Puedes ver tu RIF guardado. Para entrar a tu cuenta, '
            'conéctate.'
      : 'Sin conexión. Para entrar a tu cuenta, conéctate.';

  /// **Mi RIF**: sin biometria y sin conexion no hay como abrirlo.
  VoidCallback? get _onRifTap =>
      busy || (offline && !withBiometrics) ? null : onOpenRif;

  @override
  Widget build(BuildContext context) {
    final showAccount = mode != LinkedLoginMode.home || failures >= maxFailures;
    final insets = MediaQuery.paddingOf(context);

    return DecoratedBox(
      key: const Key('linked_login_backdrop'),
      decoration: const BoxDecoration(gradient: AppColors.loginHeaderGradient),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final minHeight = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : 0.0;
          // La vista de la cuenta no pasa por IntrinsicHeight: el campo de
          // contraseña (AppTextField) tiene un LayoutBuilder, que no admite
          // medidas intrinsecas.
          return SingleChildScrollView(
            child: showAccount
                ? _buildAccountView(width, insets, minHeight)
                : ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: IntrinsicHeight(
                      child: _buildHomeView(width, insets),
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildHomeView(double width, EdgeInsets insets) {
    // Logo vertical (857 x 600), tabla del diseno (30-nov): el 52 % del ancho,
    // con tope de 208 (360 -> 187 x 131, 390 -> 203 x 142, 400+ -> 208 x 146).
    // El alto va fijo por la proporcion: sin el, el logo mide 0 de alto
    // hasta que la imagen se decodifica y el texto de abajo salta.
    final logoWidth = math.min<double>(width * 0.52, 208);
    final logoHeight = logoWidth * 600 / 857;
    final invoiceDescription = offline
        ? 'Necesitas conexión para facturar'
        : withBiometrics
        ? 'Con tu ${kind.label}, directo'
        : 'Con tu contraseña';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: insets.top),
        if (offline)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              0,
            ),
            child: InfoBanner.info(
              key: const Key('linked_offline_strip'),
              message: _offlineMessage,
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/logos/seniat-sintesis-vertical-negativo.png',
                  key: const Key('linked_home_logo'),
                  width: logoWidth,
                  height: logoHeight,
                  semanticLabel: 'SENIAT',
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'La llave de tu formalización',
                  textAlign: TextAlign.center,
                  style: AppTypography.accessSubtitle,
                ),
              ],
            ),
          ),
        ),
        Container(
          key: const Key('linked_login_home'),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
            AppSpacing.screenHorizontal,
            math.max(insets.bottom, AppSpacing.lg),
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.sheet),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (blocked) ...[
                blockedNotice,
                const SizedBox(height: AppSpacing.md),
              ],
              Semantics(
                label: withBiometrics
                    ? 'Ingresar con tu ${kind.label}'
                    : 'Ingresar con tu contraseña',
                child: AppButton.primary(
                  key: const Key('linked_biometric_button'),
                  label: 'Ingresar',
                  icon: withBiometrics ? _biometricIcon : LucideIcons.lock,
                  isLoading: busy,
                  onPressed: offline || busy || blocked
                      ? null
                      : withBiometrics
                      ? onBiometric
                      : onPassword,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Accesos rápidos',
                style: AppTypography.cardDescription.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.neutral500,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: showQuickInvoice
                      ? [
                          Expanded(
                            child: _QuickAccessTile(
                              key: const Key('quick_access_invoice'),
                              icon: LucideIcons.receipt,
                              title: 'Facturar',
                              semanticDescription: invoiceDescription,
                              onTap: offline || busy ? null : onQuickInvoice,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _QuickAccessTile(
                              key: const Key('quick_access_rif'),
                              icon: LucideIcons.qrCode,
                              title: 'Mi RIF',
                              semanticDescription: 'Comprobante y datos',
                              onTap: _onRifTap,
                            ),
                          ),
                        ]
                      : [
                          Expanded(
                            child: _QuickAccessTile(
                              key: const Key('quick_access_rif'),
                              icon: LucideIcons.qrCode,
                              title: 'Mi RIF',
                              semanticDescription: 'Comprobante y datos',
                              onTap: _onRifTap,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          const Expanded(
                            child: _ComingSoonQuickAccessTile(
                              key: Key('quick_access_coming_soon'),
                              icon: LucideIcons.receipt,
                              title: 'Facturar',
                            ),
                          ),
                        ],
                ),
              ),
              if (appVersion != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppVersionLabel(version: appVersion),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccountView(double width, EdgeInsets insets, double minHeight) {
    final exhausted = failures >= maxFailures;
    final withPassword =
        mode == LinkedLoginMode.password && passwordForm != null;
    final logoWidth = math.min<double>(width * 0.36, 140);
    return _SpacedBetween(
      minHeight: minHeight,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: insets.top),
            if (offline)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontal,
                  0,
                ),
                child: InfoBanner.info(
                  key: const Key('linked_offline_strip'),
                  message: _offlineMessage,
                ),
              ),
            if (onBackToHome != null && (!exhausted || withPassword))
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.sm,
                    top: AppSpacing.xs,
                  ),
                  child: IconButton(
                    key: const Key('linked_back_to_home'),
                    tooltip: 'Volver',
                    onPressed: onBackToHome,
                    icon: const AppIcon(
                      LucideIcons.chevronLeft,
                      size: 24,
                      color: AppColors.surfaceWhite,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                children: [
                  SvgPicture.asset(
                    'assets/logos/seniat-sintesis-negativo.svg',
                    width: logoWidth,
                    semanticsLabel: 'SENIAT',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'La llave de tu formalización',
                    textAlign: TextAlign.center,
                    style: AppTypography.accessSubtitle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: Container(
                key: const Key('linked_login_card'),
                margin: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                ),
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.loginCardMaxWidth,
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(AppRadius.sheet),
                  boxShadow: AppColors.loginCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (blocked) ...[
                      blockedNotice,
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const Text(
                      'Ingresar como',
                      style: AppTypography.loginCardSubtitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      LoginUsername.mask(username),
                      style: AppTypography.loginCardTitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (withPassword) ...[
                      passwordForm!,
                      if (!exhausted && withBiometrics) ...[
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: AppTextLink(
                            key: const Key('linked_biometric_link'),
                            label: 'Ingresar con tu ${kind.label}',
                            onPressed: offline || busy || blocked
                                ? null
                                : onBiometric,
                          ),
                        ),
                      ],
                    ] else if (exhausted) ...[
                      InfoBanner.warning(
                        key: const Key('linked_failures_banner'),
                        message:
                            'Usa tu contraseña para continuar. '
                            'Tu ${kind.label} se activa de nuevo en tu '
                            'próximo ingreso.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton.primary(
                        key: const Key('linked_password_primary'),
                        label: 'Ingresa con tu contraseña',
                        onPressed: busy ? null : onPassword,
                      ),
                    ] else ...[
                      if (!offline && errorMessage != null) ...[
                        InfoBanner.error(
                          key: const Key('linked_error_banner'),
                          message: errorMessage,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Text(
                        'Toca para ingresar con tu ${kind.label}',
                        style: AppTypography.loginCardSubtitle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: _BiometricCircleButton(
                          icon: _biometricIcon,
                          label: 'Ingresar con tu ${kind.label}',
                          busy: busy,
                          onPressed: offline || busy || blocked
                              ? null
                              : onBiometric,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: AppTextLink(
                          key: const Key('linked_password_link'),
                          label: 'Ingresa con tu contraseña',
                          onPressed: busy ? null : onPassword,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
                AppSpacing.screenHorizontal,
                math.max(insets.bottom, AppSpacing.lg),
              ),
              child: Column(
                children: [
                  Center(
                    child: TextButton.icon(
                      key: const Key('linked_unlink_link'),
                      onPressed: busy ? null : onUnlink,
                      icon: const AppIcon(
                        LucideIcons.smartphone,
                        size: 16,
                        color: AppColors.surfaceWhite,
                      ),
                      label: Text(
                        'Desvincular este teléfono',
                        style: AppTypography.dataValue.copyWith(
                          color: AppColors.surfaceWhite,
                        ),
                      ),
                    ),
                  ),
                  if (appVersion != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    AppVersionLabel(version: appVersion, onDark: true),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Boton circular biometrico de «Ingresar como …» (72 px, Vercel 27/11).
class _BiometricCircleButton extends StatelessWidget {
  const _BiometricCircleButton({
    required this.icon,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final AppIconData icon;
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  static const _diameter = 72.0;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      key: const Key('linked_biometric_circle'),
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Opacity(
        opacity: enabled || busy ? 1 : 0.5,
        child: Material(
          color: AppColors.brand900,
          shape: const CircleBorder(),
          elevation: 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: _diameter,
              height: _diameter,
              child: Center(
                child: busy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.surfaceWhite,
                        ),
                      )
                    : AppIcon(
                        icon,
                        size: 32,
                        strokeWidth: 1.75,
                        color: AppColors.surfaceWhite,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta compacta de acceso rapido en el login vinculado (`AccesosRapidos
/// compacto` del kit v3, 27/11): icono, titulo y chevron en una fila.
class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({
    required this.icon,
    required this.title,
    required this.semanticDescription,
    required this.onTap,
    super.key,
  });

  final AppIconData icon;
  final String title;
  final String semanticDescription;
  final VoidCallback? onTap;

  static const _minHeight = 52.0;
  static const _disabledOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final radius = BorderRadius.circular(AppRadius.lg);
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppColors.softShadow,
      ),
      child: Material(
        color: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          highlightColor: AppColors.brand50,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  AppIcon(
                    icon,
                    size: 20,
                    strokeWidth: 1.75,
                    color: AppColors.brand900,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.dataValue,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  const AppIcon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: AppColors.neutral400,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title. $semanticDescription',
      excludeSemantics: true,
      onTap: onTap,
      child: enabled ? tile : Opacity(opacity: _disabledOpacity, child: tile),
    );
  }
}

/// Tarjeta compacta «Próximamente» en el login vinculado cuando
/// `FACTURACION=false`: gris, borde punteado y sin accion.
class _ComingSoonQuickAccessTile extends StatelessWidget {
  const _ComingSoonQuickAccessTile({
    required this.icon,
    required this.title,
    super.key,
  });

  final AppIconData icon;
  final String title;

  static const _minHeight = 52.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title. Próximamente',
      enabled: false,
      excludeSemantics: true,
      child: CustomPaint(
        foregroundPainter: const DashedBorderPainter(
          color: AppColors.neutral200,
          radius: AppRadius.lg,
          strokeWidth: 1,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  AppIcon(
                    icon,
                    size: 20,
                    strokeWidth: 1.75,
                    color: AppColors.neutral400,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppTypography.dataValue.copyWith(
                            color: AppColors.neutral500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Próximamente',
                          style: AppTypography.cardDescription.copyWith(
                            color: AppColors.neutral400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tres bloques —arriba, centro y abajo— que ocupan al menos [minHeight]: el
/// alto que sobra se reparte por igual antes y despues del centro, como dos
/// `Spacer`. Si no alcanza, se apilan y el scroll de afuera se encarga.
///
/// Es un render propio porque la alternativa (`IntrinsicHeight` + `Spacer`)
/// pide medidas intrinsecas, y el campo de contraseña tiene un `LayoutBuilder`
/// que no las admite.
class _SpacedBetween extends MultiChildRenderObjectWidget {
  const _SpacedBetween({required this.minHeight, required super.children})
    : assert(children.length == 3, 'arriba, centro y abajo');

  final double minHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSpacedBetween(minHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSpacedBetween renderObject,
  ) {
    renderObject.minHeight = minHeight;
  }
}

class _SpacedBetweenParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderSpacedBetween extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SpacedBetweenParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SpacedBetweenParentData> {
  _RenderSpacedBetween(this._minHeight);

  double _minHeight;
  double get minHeight => _minHeight;
  set minHeight(double value) {
    if (value == _minHeight) return;
    _minHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SpacedBetweenParentData) {
      child.parentData = _SpacedBetweenParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final childConstraints = BoxConstraints.tightFor(width: width);
    final children = <RenderBox>[];
    var used = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      child.layout(childConstraints, parentUsesSize: true);
      used += child.size.height;
      children.add(child);
    }
    final height = math.max(used, constraints.constrainHeight(_minHeight));
    final gap = (height - used) / 2;
    var y = 0.0;
    for (final (i, child) in children.indexed) {
      if (i > 0) y += gap;
      (child.parentData! as _SpacedBetweenParentData).offset = Offset(0, y);
      y += child.size.height;
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
