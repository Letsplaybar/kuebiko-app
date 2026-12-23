import 'package:material_ui/material_ui.dart';

import '../../data/models/book.dart';
import 'cover_pattern.dart';

/// Volumes of a series share their pattern.
class CoverArt extends StatelessWidget {
  const CoverArt({super.key, required this.book, this.withText = true});

  final Book book;
  final bool withText;

  static const _pairs = CoverPattern.pairs;

  @override
  Widget build(BuildContext context) {
    final seed = book.seriesId ?? book.id * 5 + 3;
    final (_, ink) = _pairs[seed % _pairs.length];
    final title = book.number == null ? book.name : book.name.replaceFirst(RegExp(r' [\d.]+$'), '');
    // long words get smaller instead of breaking
    final longest = title.split(' ').fold(0, (length, word) => word.length > length ? word.length : length);
    final titleSize = longest > 13 ? 11.5 * 13 / longest : 11.5;
    TextStyle style(double size, double height) => TextStyle(
      fontFamily: 'Roboto Condensed',
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: height,
      color: ink,
    );

    return CoverPattern(
      seed: seed,
      volume: (book.number ?? 1).toInt(),
      child: !withText
          ? null
          : LayoutBuilder(
              builder: (context, box) {
                final unit = box.maxWidth / 100;
                return Padding(
                  padding: EdgeInsets.all(8 * unit),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        textScaler: TextScaler.noScaling,
                        style: style(titleSize * unit, 1.05),
                      ),
                      if (book.number != null)
                        Text('${book.number}', textScaler: TextScaler.noScaling, style: style(26 * unit, 1.2)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
