import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/book.dart';
import 'cover_art.dart';
import '../../data/app_state.dart';

/// The picture of the provider; until it is there, and for books without one, a drawn cover.
class CoverImage extends StatelessWidget {
  const CoverImage({super.key, required this.book, this.withText = true});

  final Book book;
  final bool withText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: GetIt.instance<AppState>().coverOf(book),
      builder: (context, snapshot) {
        final drawn = CoverArt(book: book, withText: withText);
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) return drawn;
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          frameBuilder: (_, image, frame, atOnce) => atOnce || frame != null ? image : drawn,
          errorBuilder: (_, _, _) => drawn,
        );
      },
    );
  }
}
