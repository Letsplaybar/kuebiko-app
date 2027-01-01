import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_state.dart';
import '../../data/app_scope.dart';
import '../../data/models/series.dart';
import '../../data/models/book.dart';
import '../../dialogs/edit_dialog.dart';
import '../../l10n.dart';
import '../common/feedback.dart';

/// What an admin can do with a series (#43): the menu of the series cards and the buttons of the series page share
/// it.
abstract final class SeriesActions {
  /// Only on a server; local libraries have no series of their own.
  static bool canManage(){
    final AppState state = GetIt.instance<AppState>();
    return state.isAdmin && state.server != null;
  }

  static void edit(BuildContext context, Series series) => showDialog<void>(
    context: context,
    builder: (_) => EditDialog.series(series: series),
  );

  /// Asks with the number of volumes, deletes on the server and goes to the series of the library.
  static Future<void> delete(BuildContext context, Series series) async {
    final state = AppScope.read(context);
    final router = GoRouter.of(context);
    final l = context.l10n;
    final books = await state.loadBooksOf(series, again: true).catchError((_) => series.books ?? const <Book>[]);
    if (!context.mounted) return;
    final sure = await confirm(
      context,
      title: l.deleteTitle(series.name),
      text: books.isEmpty ? l.deleteSeriesText : l.deleteSeriesWithBooks(books.length),
      action: l.deleteOnServer,
    );
    if (!sure || !context.mounted) return;
    final worked = await attempt(context, () => state.deleteSeries(series), done: l.deleted(series.name));
    if (worked) router.go('/library/${series.libraryId}/series');
  }

  /// The details from AniList, MangaBaka and aniSearch again (#74), in the background.
  static Future<void> refresh(BuildContext context, Series series) => attempt(
    context,
    () => AppScope.read(context).refreshSeriesMetadata(series),
    done: context.l10n.seriesMetadataQueued(series.name),
  );

  static List<Widget> menu(BuildContext context, Series series) {
    final l = context.l10n;
    return [
      MenuItemButton(
        leadingIcon: const Icon(Icons.edit_outlined),
        onPressed: () => edit(context, series),
        child: Text(l.editMetadata),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.refresh),
        onPressed: () => refresh(context, series),
        child: Text(l.reloadSeriesMetadata),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.delete_outline),
        onPressed: () => delete(context, series),
        child: Text(l.deleteOnServer),
      ),
    ];
  }

  /// The same on a phone, as a list.
  static Future<void> sheet(BuildContext context, Series series) {
    final l = context.l10n;
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      builder: (sheet) {
        Widget entry(IconData icon, String label, void Function() action) => ListTile(
          leading: Icon(icon),
          title: Text(label),
          onTap: () {
            Navigator.pop(sheet);
            action();
          },
        );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(title: Text(series.name, style: Theme.of(context).textTheme.titleLarge)),
              entry(Icons.edit_outlined, l.editMetadata, () => edit(context, series)),
              entry(Icons.refresh, l.reloadSeriesMetadata, () => refresh(context, series)),
              entry(Icons.delete_outline, l.deleteOnServer, () => delete(context, series)),
            ],
          ),
        );
      },
    );
  }
}
