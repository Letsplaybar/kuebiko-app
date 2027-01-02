import 'package:event/event.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api show Conversion;

import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import '../../services/ebook/chapter_book.dart';
import 'book_actions.dart';
import '../cover/cover.dart';
import '../../data/app_state.dart';

/// Cover with the title below. Pointing at it shows three dots next to the title; they, a right
/// click and a long press open the menu of the book.
class BookCard extends StatefulWidget {
  const BookCard({super.key, required this.book});

  /// Space for the text below the cover.
  /// Title in two lines, the number of the volume or chapter and the author.
  static double textHeight(BuildContext context) => 12 + MediaQuery.textScalerOf(context).scale(69);

  final Book book;

  @override
  State<BookCard> createState() => _BookCardState();
}

class _BookCardState extends State<BookCard> {
  final _menu = MenuController();
  final _card = GlobalKey();
  bool _hovered = false;
  bool _focused = false;
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // only events about this book build the card again
    state.bookDataFetchedEvent.subscribe(_bookChanged);
    state.bookStoredOnDeviceEvent.subscribe(_bookChanged);
    state.bookRemovedFromDeviceEvent.subscribe(_bookChanged);
    state.positionSavedEvent.subscribe(_positionSaved);
    state.conversionFinishedEvent.subscribe(_converted);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // only what gets on the screen is loaded completely
    state.loadDetails(widget.book).catchError((_) {});
  }

  void _update() {
    if (mounted) setState(() {});
  }

  void _bookChanged(Value<Book>? args) {
    if (args?.value.id == widget.book.id) _update();
  }

  void _positionSaved(Values<Book, int>? args) {
    if (args?.value1.id == widget.book.id) _update();
  }

  void _converted(Values<Book, api.Conversion>? args) {
    if (args?.value1.id == widget.book.id) _update();
  }

  /// "Volume 12", or "Chapter 12" for books that are chapters; 1.5 stays 1.5.
  String _numberLabel(BuildContext context, num number) {
    final text = number == number.truncate() ? '${number.toInt()}' : '$number';
    return widget.book.source is ChapterBook ? context.l10n.bookChapter(text) : context.l10n.bookVolume(text);
  }

  void _openAt(Offset global) {
    if (Dimens.isCompact(context)) {
      BookActions.sheet(context, widget.book);
      return;
    }
    final box = _card.currentContext!.findRenderObject()! as RenderBox;
    _menu.open(position: box.globalToLocal(global));
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final theme = Theme.of(context);
    final colors = KuebikoColors.of(context);
    final active = _hovered || _focused;
    // without a mouse there is nothing to point with
    final touch = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

    final cover = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: active ? colors.accentText : Colors.transparent, width: 3),
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: active ? .45 : .25),
            blurRadius: active ? 18 : 8,
            offset: Offset(0, active ? 8 : 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Cover(book: book),
          // the same as the entry of the menu, one touch away
          Positioned(
            top: 6,
            left: 6,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 100),
              opacity: active || touch ? 1 : 0,
              child: IconButton.filledTonal(
                tooltip: BookActions.markLabel(context.l10n, book),
                visualDensity: touch ? VisualDensity.standard : VisualDensity.compact,
                iconSize: 20,
                icon: Icon(book.isFinished ? Icons.remove_done_outlined : Icons.done_all),
                onPressed: () => BookActions.toggleRead(context, book),
              ),
            ),
          ),
        ],
      ),
    );

    Widget dots(MenuController menu) => AnimatedOpacity(
      duration: const Duration(milliseconds: 100),
      opacity: active || touch || menu.isOpen ? 1 : 0,
      child: Builder(
        builder: (button) => IconButton(
          tooltip: context.l10n.menuOf(book.name),
          visualDensity: touch ? VisualDensity.standard : VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: touch
              ? const BoxConstraints.tightFor(width: 44, height: 48)
              : const BoxConstraints.tightFor(width: 28, height: 36),
          alignment: touch ? Alignment.topRight : Alignment.center,
          icon: const Icon(Icons.more_vert, size: 22),
          onPressed: () {
            final box = button.findRenderObject()! as RenderBox;
            menu.isOpen ? menu.close() : _openAt(box.localToGlobal(box.size.bottomLeft(Offset.zero)));
          },
        ),
      ),
    );

    return MenuAnchor(
      controller: _menu,
      menuChildren: BookActions.menu(context, book),
      onOpen: () => setState(() {}),
      onClose: () {
        if (mounted) setState(() {});
      },
      builder: (context, menu, _) => MouseRegion(
        key: _card,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                label: book.name,
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => context.push('/book/${book.id}'),
                  onSecondaryTapDown: (details) => _openAt(details.globalPosition),
                  onLongPress: () {
                    final box = _card.currentContext!.findRenderObject()! as RenderBox;
                    _openAt(box.localToGlobal(box.size.center(Offset.zero)));
                  },
                  child: cover,
                ),
              ),
              const SizedBox(height: 8),
              // the dots lie over the edge of the text: large enough for fingers, small for the eye
              Stack(
                children: [
                  Container(
                    width: double.infinity,
                    constraints: BoxConstraints(minHeight: touch ? 48 : 36),
                    padding: EdgeInsets.only(right: touch ? 20 : 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(height: 1.15),
                        ),
                        // long titles hide a number at their end
                        if (book.number case final number?)
                          Text(
                            _numberLabel(context, number),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(height: 1.25),
                          ),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.25),
                        ),
                      ],
                    ),
                  ),
                  Positioned(top: 0, right: 0, child: dots(menu)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    state.bookDataFetchedEvent.unsubscribe(_bookChanged);
    state.bookStoredOnDeviceEvent.unsubscribe(_bookChanged);
    state.bookRemovedFromDeviceEvent.unsubscribe(_bookChanged);
    state.positionSavedEvent.unsubscribe(_positionSaved);
    state.conversionFinishedEvent.unsubscribe(_converted);
    super.dispose();
  }
}
