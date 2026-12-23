import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../theme/kuebiko_colors.dart';
import 'series_sections.dart';
import 'loaded_picture.dart';

/// A writer, artist or character: round picture, name, role; a tap opens its page at the source.
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person});

  final api.SeriesPerson person;

  static const width = 104.0;
  static const height = 168.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = KuebikoColors.of(context);
    final initials = person.name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.isEmpty ? '' : w[0]).join();
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Text(initials.toUpperCase(), style: text.titleLarge?.copyWith(color: colors.muted))),
    );
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: person.url == null ? null : () => openSource(person.url),
        child: Column(
          children: [
            ClipOval(
              child: SizedBox.square(
                dimension: 88,
                child: person.hasImage
                    ? LoadedPicture(owner: person, load: () => person.image(maxWidth: 176), placeholder: placeholder)
                    : placeholder,
              ),
            ),
            const SizedBox(height: 8),
            Text(person.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: text.bodyMedium),
            Text(
              person.role,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
