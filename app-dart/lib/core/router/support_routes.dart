import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';
import 'package:seniat/features/support/domain/entities/report_kind.dart';
import 'package:seniat/features/support/presentation/screens/assistant_screen.dart';
import 'package:seniat/features/support/presentation/screens/help_center_screen.dart';
import 'package:seniat/features/support/presentation/screens/help_video_screen.dart';
import 'package:seniat/features/support/presentation/screens/help_videos_screen.dart';
import 'package:seniat/features/support/presentation/screens/offices_screen.dart';
import 'package:seniat/features/support/presentation/screens/report_problem_screen.dart';
import 'package:seniat/features/support/presentation/screens/support_chat_screen.dart';
import 'package:seniat/features/support/presentation/screens/support_contact_screen.dart';
import 'package:seniat/features/support/presentation/screens/terms_screen.dart';

/// Rutas de atencion al contribuyente.
abstract final class SupportRoutes {
  /// Asistente tributario.
  static const assistant = '/asistente';

  /// Si el asistente esta en esta entrega. Apagado como en el diseño
  /// (`ASESOR = false`): sin el, `/asistente` por enlace directo lleva al
  /// Inicio (PER-29). Va junto a `ServicesScreen.helpSectionEnabled`.
  static const assistantEnabled = false;

  /// Ayuda y soporte. Publica como todo `/help`: se llega desde el onboarding.
  static const contact = '${Routes.help}/soporte';

  /// Chat con un asesor.
  static const chat = '${Routes.help}/chat';

  /// Reportar. Patron sin el tipo: usar [reportPath].
  static const report = '${Routes.help}/reportar';

  /// Oficinas del SENIAT: donde estan y su horario. Publica, como toda la
  /// ayuda. Reemplaza a `/help/cita`, que agendaba una cita que no existe.
  static const offices = '${Routes.help}/oficinas';

  /// Videos de ayuda. Publica, como toda la ayuda. Con `?tema=` abre
  /// filtrada (`HelpVideoTopic.name`).
  static const videos = '${Routes.help}/videos';

  /// Reproductor de un video. Patron: usar [videoPath].
  static const videoPattern = '$videos/:id';

  /// URL del reproductor del video [id].
  static String videoPath(String id) => '$videos/$id';

  /// URL de Reportar para [kind].
  static String reportPath(ReportKind kind) => '$report?tipo=${kind.name}';

  /// Construye las rutas.
  ///
  /// [onAssistantAction] lo inyecta el router: el asistente **propone** un
  /// destino y quien decide a donde va es el mapa de navegacion. Recibe el
  /// `BuildContext` porque el unico que existe es el del builder de la ruta.
  static List<RouteBase> build({
    required void Function(BuildContext context, AssistantAction action)
    onAssistantAction,
  }) => [
    GoRoute(
      path: Routes.help,
      builder: (context, state) => HelpCenterScreen(
        onBack: context.canPop() ? context.pop : null,
        onContactSupport: () => context.push(contact),
        onOpenVideo: (id) => context.push(videoPath(id)),
        onAllVideos: () => context.push(videos),
      ),
    ),
    GoRoute(
      path: videos,
      builder: (context, state) => HelpVideosScreen(
        initialTopic: HelpVideoTopic.byName(
          state.uri.queryParameters['tema'],
        ),
        onBack: context.canPop() ? context.pop : null,
        onOpen: (id) => context.push(videoPath(id)),
      ),
    ),
    GoRoute(
      path: videoPattern,
      // Un id que no existe (un enlace viejo) cae en la lista.
      redirect: (context, state) =>
          helpVideoById(state.pathParameters['id'] ?? '') == null
          ? videos
          : null,
      builder: (context, state) => HelpVideoScreen(
        // El id del video es la clave: otro video arranca de cero.
        key: ValueKey(state.pathParameters['id']),
        video: helpVideoById(state.pathParameters['id']!)!,
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
    GoRoute(
      path: Routes.privacy,
      builder: (context, state) =>
          TermsScreen(onBack: context.canPop() ? context.pop : null),
    ),
    GoRoute(
      path: contact,
      builder: (context, state) => Consumer(
        builder: (context, ref, _) => SupportContactScreen(
          onBack: context.canPop() ? context.pop : null,
          onOffices: () => context.push(offices),
          onHelpCenter: () => context.push(Routes.help),
          onCall: (number) =>
              ref.read(externalLinkServiceProvider).dial(number),
        ),
      ),
    ),
    // Chat y reportes contestan frases fijas y un numero de caso inventado:
    // sin backend (B-31) solo existen con `USE_FAKE_AUTH` (decision de
    // Ezequiel, 2026-11-23).
    if (AppConfig.useFakeAuth) ...[
      GoRoute(
        path: chat,
        builder: (context, state) =>
            SupportChatScreen(onBack: context.canPop() ? context.pop : null),
      ),
      GoRoute(
        path: report,
        builder: (context, state) {
          final kind = ReportKind.values
              .where((k) => k.name == state.uri.queryParameters['tipo'])
              .firstOrNull;
          return ReportProblemScreen(
            kind: kind ?? ReportKind.problem,
            onBack: context.canPop() ? context.pop : null,
            onDone: () => _leave(context),
          );
        },
      ),
    ],
    GoRoute(
      path: offices,
      builder: (context, state) => Consumer(
        builder: (context, ref, _) => OfficesScreen(
          onBack: context.canPop() ? context.pop : null,
          onDirections: (office) async {
            final opened = await ref
                .read(externalLinkServiceProvider)
                .open(office.mapsUri);
            if (opened || !context.mounted) return;
            showAppToast(
              context,
              'No pudimos abrir el mapa',
              tone: AppToastTone.error,
            );
          },
        ),
      ),
    ),
    GoRoute(
      path: assistant,
      redirect: (context, state) =>
          AppConfig.useFakeAuth && assistantEnabled ? null : Routes.home,
      builder: (context, state) => AssistantScreen(
        onBack: context.canPop() ? context.pop : null,
        onAction: (action) => onAssistantAction(context, action),
      ),
    ),
  ];

  /// Sale de un resultado. Por enlace directo no hay nada detras.
  static void _leave(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.home);
}
