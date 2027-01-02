import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/library.dart';
import '../../dialogs/library_dialog.dart';
import '../../l10n.dart';
import '../common/feedback.dart';
import '../../data/app_state.dart';

/// What can be started for a whole library. The result appears under the tasks.
abstract final class LibraryActions {
  static Future<void> scan(BuildContext context, Library library) {
    final AppState state = GetIt.instance<AppState>();
    return attempt(context, () => state.scan(library), done: context.l10n.scanStarted(library.name), tasks: true);
  }

  /// Asks first: the server overwrites every field that is not locked.
  static Future<void> renewMetadata(BuildContext context, Library library) async {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    final sure = await confirm(
      context,
      title: l.renewMetadataTitle,
      text: l.renewMetadataText(library.name),
      action: l.renewMetadata,
    );
    if (!sure || !context.mounted) return;
    await attempt(context, () => state.renewMetadata(library), done: l.renewMetadataStarted(library.name), tasks: true);
  }

  static void edit(BuildContext context, Library library) => showDialog<void>(
    context: context,
    builder: (_) => LibraryDialog(library: library),
  );

  static Future<void> remove(BuildContext context, Library library) async {
    final AppState state = GetIt.instance<AppState>();
    final router = GoRouter.of(context);
    final l = context.l10n;
    final sure = await confirm(
      context,
      title: l.removeLibraryTitle(library.name),
      text: state.server == null ? l.removeLocalLibraryText : l.removeLibraryText,
      action: l.removeLibrary,
    );
    if (!sure || !context.mounted) return;
    if (await attempt(context, () => state.removeLibrary(library))) router.go('/libraries');
  }
}
