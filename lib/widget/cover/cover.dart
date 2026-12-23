import 'package:material_ui/material_ui.dart';

import '../../data/models/book.dart';
import 'reading_bar.dart';
import 'finished_mark.dart';
import 'cover_image.dart';

/// A book cover in portrait format with the reading state on it.
class Cover extends StatelessWidget {
  const Cover({super.key, required this.book, this.showState = true, this.radius = 6});

  static const aspectRatio = 2 / 3;

  final Book book;
  final bool showState;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(book: book),
            if (showState && book.isReading && book.maxPage > 0)
              Align(
                alignment: Alignment.bottomCenter,
                child: ReadingBar(value: book.progress),
              ),
            if (showState && book.isFinished) const Positioned(right: 6, bottom: 6, child: FinishedMark()),
          ],
        ),
      ),
    );
  }
}
