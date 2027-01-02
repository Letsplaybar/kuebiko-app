import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../data/app_scope.dart';
import '../../data/models/book_sort.dart';
import '../../data/models/series.dart';
import '../../dialogs/source_ids_dialog.dart';
import '../../widget/common/loaded.dart';
import '../../widget/library/sorted_books.dart';
import '../../widget/series/series_menu.dart';
import '../../data/app_state.dart';
import 'series_head.dart';
import 'series_page_sections.dart';

/// Everything known about a series (#29): its head with the data of AniList, MangaBaka and aniSearch, the volumes
/// right below, then writers, characters, reviews and similar series. Each part loads on its own; a server or
/// provider without them simply shows less.
class SeriesPage extends StatefulWidget {
  const SeriesPage({super.key, required this.series});

  final Series series;

  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  late Future<api.SeriesDetails?> _details = _load(widget.series.source.details);
  late final Future<api.SeriesSuggestions?> _suggestions = _load(widget.series.source.suggestions);
  final AppState state = GetIt.instance<AppState>();

  /// The volumes that are not on the server (#69); none without a Kuebiko server.
  late final Future<List<api.MissingVolume>> _missing =
      AppScope.read(context).server?.releases.missing(widget.series.id).catchError((_) => <api.MissingVolume>[]) ??
      Future.value(const []);

  static Future<T?> _load<T>(Future<T?> Function() load) async {
    try {
      return await load();
    } catch (_) {
      return null;
    }
  }

  Future<void> _editSources(api.SeriesDetails details) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => SourceIdsDialog(series: widget.series, details: details),
    );
    if (saved != true || !mounted) return;
    final reloaded = _load(widget.series.source.details);
    setState(() {
      _details = reloaded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final series = widget.series;
    return Loaded(
      key: ValueKey(series.id),
      load: () => state.loadBooksOf(series),
      builder: (context, loaded, _) {
        final books = series.books ?? loaded;
        return FutureBuilder<api.SeriesDetails?>(
          future: _details,
          builder: (context, snapshot) {
            final details = snapshot.data;
            return SortedBooks(
              books: books,
              initialSort: BookSort.number,
              header: SeriesHead(
                series: series,
                books: books,
                details: details,
                onDelete: () => _delete(context),
                onEditSources: details == null || !state.isAdmin ? null : () => _editSources(details),
              ),
              footer: [
                SliverToBoxAdapter(
                  child: SeriesPageSections(series: series, details: details, suggestions: _suggestions, missing: _missing),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _delete(BuildContext context) => SeriesActions.delete(context, widget.series);
}
