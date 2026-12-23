import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show AuthorWork;

import '../../l10n.dart';
import '../../theme/kuebiko_colors.dart';
import '../../widget/cover/cover.dart';
import '../../widget/series/series_sections.dart';
import '../../widget/series/loaded_picture.dart';
import '../../widget/series/elsewhere_tile.dart';

/// Another work of an author: cover, title, what the author did; a tap opens AniList.
class WorkTile extends StatelessWidget {
  const WorkTile({super.key, required this.work});

  final AuthorWork work;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = KuebikoColors.of(context);
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Center(child: Text(work.title, textAlign: TextAlign.center, maxLines: 5, overflow: TextOverflow.ellipsis)),
      ),
    );
    return SizedBox(
      width: ElsewhereTile.width,
      child: Tooltip(
        message: context.l10n.openAt('AniList'),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => openSource(work.url),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: Cover.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: work.hasImage
                      ? LoadedPicture(owner: work, load: () => work.image(maxWidth: 256), placeholder: placeholder)
                      : placeholder,
                ),
              ),
              const SizedBox(height: 6),
              Text(work.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
              Text(
                [if (work.role != null) work.role!, 'AniList'].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
