import 'package:flutter/material.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/help_video_rail.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/markup_text.dart';
import 'package:seniat/core/widgets/search_filters.dart';

/// Todos los videos de ayuda: el `VideosAyuda` del diseno del 21/11.
///
/// Buscador «Buscar un video» (titulo, pasos, claves y tema, sin tildes),
/// filtros por tema y la lista agrupada por tema con su total. Con
/// [initialTopic] (`?tema=`) abre filtrada. **No navega**: [onOpen] abre un
/// video.
class HelpVideosScreen extends StatefulWidget {
  /// Crea la pantalla.
  const HelpVideosScreen({
    required this.onOpen,
    super.key,
    this.onBack,
    this.initialTopic,
  });

  /// Abre el video de ese id.
  final ValueChanged<String> onOpen;

  /// Vuelve a donde estaba.
  final VoidCallback? onBack;

  /// Tema con el que abre filtrada.
  final HelpVideoTopic? initialTopic;

  @override
  State<HelpVideosScreen> createState() => _HelpVideosScreenState();
}

class _HelpVideosScreenState extends State<HelpVideosScreen> {
  final _search = TextEditingController();
  late final Set<HelpVideoTopic> _topics = {?widget.initialTopic};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _search.clear();
    _topics.clear();
  });

  @override
  Widget build(BuildContext context) {
    final words = foldSearchText(
      _search.text,
    ).split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    final shown = [
      for (final video in availableHelpVideos)
        if ((_topics.isEmpty || _topics.contains(video.topic)) &&
            words.every(_searchableText(video).contains))
          video,
    ];
    final filtering = _topics.isNotEmpty || words.isNotEmpty;

    return InternalScaffold(
      title: 'Videos de ayuda',
      subtitle: 'Cada proceso de la app, paso a paso, en un video corto.',
      onBack: widget.onBack,
      children: [
        AppSearchBar(
          controller: _search,
          fieldKey: 'help_videos_search',
          hint: 'Buscar un video',
          onChanged: (_) => setState(() {}),
        ),
        QuickFilterRow(
          label: 'Temas',
          keyPrefix: 'help_videos_topic_',
          options: [
            for (final topic in HelpVideoTopic.values)
              (
                key: topic.name,
                label: topic.label,
                selected: _topics.contains(topic),
              ),
          ],
          onTap: (key) => setState(() {
            final topic = HelpVideoTopic.byName(key)!;
            if (!_topics.remove(topic)) _topics.add(topic);
          }),
        ),
        if (filtering)
          ResultsLine(
            count: shown.length,
            onClear: _clear,
            clearKey: const Key('help_videos_clear'),
          ),
        if (shown.isEmpty) ...[
          const EmptyStateView(
            icon: LucideIcons.search,
            iconColor: AppColors.textSecondary,
            title: 'No hay videos con esta búsqueda',
          ),
          AppButton.secondary(
            key: const Key('help_videos_clear_empty'),
            label: 'Limpiar filtros',
            onPressed: _clear,
          ),
        ],
        for (final topic in HelpVideoTopic.values)
          if (shown.where((video) => video.topic == topic).toList()
              case final videos when videos.isNotEmpty)
            TabSection(
              key: Key('help_videos_section_${topic.name}'),
              title: topic.label,
              trailing: Text(
                videos.length == 1 ? '1 video' : '${videos.length} videos',
                style: AppTypography.cardDescription,
              ),
              child: GroupedList(
                rows: [
                  for (final video in videos)
                    _VideoRow(
                      video: video,
                      onTap: () => widget.onOpen(video.id),
                    ),
                ],
              ),
            ),
      ],
    );
  }

  static String _searchableText(HelpVideo video) => foldSearchText(
    [
      video.title,
      ...video.steps,
      video.keywords,
      video.topic.label,
    ].join(' '),
  );
}

/// Minusculas, sin tildes (tampoco la de la «ñ», como el NFD del diseno) y
/// sin la marca `**`: quien escribe en el telefono no pone acentos.
String foldSearchText(String text) =>
    stripBoldMarkup(text)
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');

/// Fila de un video: miniatura azul con su icono y el play amarillo, titulo y
/// «0:29, 5 pasos» (`FilaVideo`).
class _VideoRow extends StatelessWidget {
  const _VideoRow({required this.video, required this.onTap});

  final HelpVideo video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final time = formatVideoTime(video.duration);
    return Semantics(
      button: true,
      label: 'Ver video: ${video.title}, $time',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('help_videos_row_${video.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 50,
                  height: 64,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: ColoredBox(
                      color: AppColors.brand900,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: AppColors.videoCardLight,
                              ),
                            ),
                          ),
                          Center(
                            child: AppIcon(
                              video.icon,
                              size: 22,
                              strokeWidth: 1.6,
                              color: AppColors.surfaceWhite,
                            ),
                          ),
                          const Positioned(
                            right: 4,
                            bottom: 4,
                            child: PlayBadge(size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(video.title, style: AppTypography.optionTitle),
                      const SizedBox(height: 2),
                      Text(
                        '$time, ${video.steps.length} pasos',
                        style: AppTypography.cardDescription,
                      ),
                    ],
                  ),
                ),
                const AppIcon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: AppColors.neutral400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
