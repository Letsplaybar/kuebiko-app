import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../l10n.dart';
import '../../theme/kuebiko_colors.dart';
import '../cover/cover.dart';
import 'series_sections.dart';
import 'loaded_picture.dart';

/// A series that is not on this server, with a link to its source.
class ElsewhereTile extends StatelessWidget {
  const ElsewhereTile({super.key, required this.title});

  final api.AniListTitle title;

  static const width = 128.0;
  static double get height => width / Cover.aspectRatio + 58;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = KuebikoColors.of(context);
    final source = title.source == 'mangabaka' ? 'MangaBaka' : 'AniList';
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: Text(title.title, textAlign: TextAlign.center, maxLines: 5, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
    return SizedBox(
      width: width,
      child: Tooltip(
        message: context.l10n.openAt(source),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => openSource(title.url),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: Cover.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: title.hasImage
                      ? LoadedPicture(owner: title, load: () => title.image(maxWidth: 256), placeholder: placeholder)
                      : placeholder,
                ),
              ),
              const SizedBox(height: 6),
              Text(title.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
              Text(source, style: text.bodySmall?.copyWith(color: colors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
