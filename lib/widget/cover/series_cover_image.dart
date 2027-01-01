import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/series.dart';
import '../../data/app_state.dart';

/// The cover of a series (#24): the one of its first volume, chosen by the server; [fallback] until it is there.
class SeriesCoverImage extends StatelessWidget {
  const SeriesCoverImage({super.key, required this.series, required this.fallback});

  final Series series;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: GetIt.instance<AppState>().seriesCoverOf(series),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) return fallback;
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          frameBuilder: (_, image, frame, atOnce) => atOnce || frame != null ? image : fallback,
          errorBuilder: (_, _, _) => fallback,
        );
      },
    );
  }
}
