import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/models/series.dart';
import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../dialogs/edit_dialog.dart' show typeLabel;
import '../library/term_links.dart';
import '../../widget/book/format_label.dart';
import '../../widget/book/book_actions.dart';
import '../../widget/cover/reading_bar.dart';
import '../../widget/cover/finished_mark.dart';
import '../../widget/common/feedback.dart';
import '../../data/app_state.dart';

class BookInfo extends StatelessWidget {
  const BookInfo({super.key, required this.book, required this.series});

  final Book book;
  final Series? series;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final AppState state = GetIt.instance<AppState>();
    final locale = Localizations.localeOf(context).toString();
    final facts = [
      if (book.type != null) (l.type, typeLabel(l, book.type!)),
      if (book.publisher.isNotEmpty) (l.publisher, book.publisher),
      if (book.released != null) (l.released, DateFormat.yMd(locale).format(book.released!)),
      if (book.language.isNotEmpty) (l.language, book.language),
      if (book.ageRating.isNotEmpty) (l.ageRating, book.ageRating),
      if (book.formats.isNotEmpty) (l.formats, book.formats.map((f) => f.label).join(', ')),
      if (book.isbn.isNotEmpty) ('ISBN', book.isbn),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(book.name, style: text.headlineLarge),
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(book.author, style: text.titleMedium),
            if (series != null)
              TextButton(onPressed: () => context.push('/series/${series!.id}'), child: Text(series!.name)),
          ],
        ),
        if (book.isReading || book.isFinished) ...[
          const SizedBox(height: 14),
          if (book.isFinished)
            Row(children: [const FinishedMark(), const SizedBox(width: 8), Text(l.finished)])
          else
            Row(
              children: [
                SizedBox(
                  width: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: ReadingBar(
                      value: book.progress,
                      height: 6,
                      track: Theme.of(context).brightness == Brightness.dark ? Brand.background : Brand.shadow2,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(child: Text(l.pageOf(book.page, book.maxPage), style: text.bodyMedium)),
              ],
            ),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => BookActions.read(context, book),
              icon: const Icon(Icons.menu_book),
              label: Text(BookActions.readLabel(l, book)),
            ),
            if (BookActions.canDownload(state))
              _MenuButton(
                icon: Icons.download_outlined,
                label: l.download,
                items: BookActions.downloadItems(context, book),
              ),
            if (state.canConvert)
              _MenuButton(icon: Icons.swap_horiz, label: l.convert, items: BookActions.convertItems(context, book)),
            if (state.isAdmin)
              OutlinedButton.icon(
                onPressed: () => BookActions.edit(context, book),
                icon: const Icon(Icons.edit_outlined, size: 20),
                label: Text(l.edit),
              ),
            if (!book.isStored && !state.web) _StoreButton(book: book),
            if (BookActions.canRemoveFromDevice(state, book))
              OutlinedButton.icon(
                onPressed: () => BookActions.removeFromDevice(context, book),
                icon: const Icon(Icons.phonelink_erase, size: 20),
                label: Text(l.removeFromDevice),
              ),
            if (BookActions.canDelete(state))
              IconButton(
                tooltip: state.server == null ? l.delete : l.deleteOnServer,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final router = GoRouter.of(context);
                  final library = book.libraryId;
                  if (await BookActions.delete(context, book)) {
                    router.canPop() ? router.pop() : router.go('/library/$library');
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SelectableText(book.description, style: text.bodyLarge?.copyWith(height: 1.55)),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 32,
          runSpacing: 14,
          children: [
            for (final (label, value) in facts)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: text.bodySmall),
                  // to copy, like the ISBN (#63)
                  SelectableText(value, style: text.titleSmall),
                ],
              ),
            // they lead to the works of the library with the same genre or tag (#55)
            for (final (label, names, tags) in [(l.genres, book.genres, false), (l.tags, book.tags, true)])
              if (names.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: text.bodySmall),
                    if (state.hasAuthors(state.library(book.libraryId)!))
                      TermLinks(library: book.libraryId, names: names, tags: tags)
                    else
                      Text(names.join(', '), style: text.titleSmall),
                  ],
                ),
          ],
        ),
      ],
    );
  }
}

/// Keeps a book on this device to read it without a connection.
class _StoreButton extends StatefulWidget {
  const _StoreButton({required this.book});

  final Book book;

  @override
  State<_StoreButton> createState() => _StoreButtonState();
}

class _StoreButtonState extends State<_StoreButton> {
  bool _running = false;
  double? _progress;
  final AppState state = GetIt.instance<AppState>();

  Future<void> _store() async {
    setState(() => _running = true);
    await attempt(context, () async {
      await for (final progress in state.store(widget.book)) {
        if (mounted) setState(() => _progress = progress);
      }
    });
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return OutlinedButton.icon(
      onPressed: _running ? null : _store,
      icon: _running
          ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(value: _progress, strokeWidth: 2))
          : const Icon(Icons.download_for_offline_outlined, size: 20),
      label: Text(
        !_running
            ? l.keepOffline
            : _progress == null
            ? l.preparing
            : '${l.downloading} ${(_progress! * 100).round()} %',
      ),
    );
  }
}

/// A button that opens a list of formats.
class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.icon, required this.label, required this.items});

  final IconData icon;
  final String label;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: items,
      alignmentOffset: const Offset(0, 4),
      builder: (context, menu, _) => OutlinedButton(
        onPressed: items.isEmpty ? null : () => menu.isOpen ? menu.close() : menu.open(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Text(label),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );
  }
}
