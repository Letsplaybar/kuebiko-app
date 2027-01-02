import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/book.dart';
import '../../data/models/series.dart';
import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import '../cover/cover.dart';
import '../cover/reading_bar.dart';
import '../cover/finished_mark.dart';
import '../cover/cover_image.dart';
import '../cover/series_cover_image.dart';
import 'series_menu.dart';
import '../../data/app_state.dart';

/// The first volume in front of the next ones, so that a series does not look like a book.
class SeriesCard extends StatefulWidget {
  const SeriesCard({super.key, required this.series, this.footer});

  final Series series;

  /// Under the name instead of the number of volumes.
  final String? footer;

  @override
  State<SeriesCard> createState() => _SeriesCardState();
}

class _SeriesCardState extends State<SeriesCard> {
  bool _active = false;
  final _menu = MenuController();
  final _card = GlobalKey();
  final AppState state = GetIt.instance<AppState>();

  /// Admins edit and delete here (#43): a menu at the pointer, on a phone a list.
  void _openAt(Offset global) {
    if (!SeriesActions.canManage()) return;
    if (Dimens.isCompact(context)) {
      SeriesActions.sheet(context, widget.series);
      return;
    }
    final box = _card.currentContext!.findRenderObject()! as RenderBox;
    _menu.open(position: box.globalToLocal(global));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    state.loadBooksOf(widget.series).catchError((_) => const <Book>[]);
  }

  @override
  void initState() {
    state.seriesDetailsLoadedEvent.subscribe(_update);
    super.initState();
  }

  void _update(_) {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final books = widget.series.books ?? const <Book>[];
    final text = Theme.of(context).textTheme;
    final done = books.where((b) => b.isFinished).length;

    final stack = AspectRatio(
      aspectRatio: Cover.aspectRatio,
      child: LayoutBuilder(
        builder: (context, box) {
          final step = box.maxWidth * .07;
          final behind = books.skip(1).take(2).toList();
          return Stack(
            children: [
              for (var i = behind.length; i > 0; i--)
                Positioned(
                  left: step * i,
                  right: step * (behind.length - i),
                  top: step * (behind.length - i) * 1.5,
                  bottom: step * i * 1.5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverImage(book: behind[i - 1], withText: false),
                        ColoredBox(color: Brand.font.withValues(alpha: .16 * i)),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: step * behind.length,
                top: step * behind.length * 1.5,
                bottom: 0,
                child: Container(
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _active ? KuebikoColors.of(context).accentText : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  decoration: const BoxDecoration(
                    boxShadow: [BoxShadow(color: Color(0x661F2041), blurRadius: 8, offset: Offset(2, 3))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (widget.series.source.hasCover)
                          SeriesCoverImage(
                            series: widget.series,
                            fallback: books.isEmpty ? const ColoredBox(color: Brand.shadow) : CoverImage(book: books.first),
                          )
                        else if (books.isEmpty)
                          const ColoredBox(color: Brand.shadow)
                        else
                          CoverImage(book: books.first),
                        if (books.isNotEmpty && done == books.length)
                          const Positioned(right: 6, bottom: 6, child: FinishedMark())
                        else if (done > 0)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: ReadingBar(value: done / books.length),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    final manage = SeriesActions.canManage();
    final card = InkWell(
      key: _card,
      borderRadius: BorderRadius.circular(6),
      onHover: (value) => setState(() => _active = value),
      onFocusChange: (value) => setState(() => _active = value),
      onTap: () => context.push('/series/${widget.series.id}'),
      onSecondaryTapDown: manage ? (details) => _openAt(details.globalPosition) : null,
      onLongPress: manage
          ? () {
              final box = _card.currentContext!.findRenderObject()! as RenderBox;
              _openAt(box.localToGlobal(box.size.center(Offset.zero)));
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          stack,
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.series.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(height: 1.15),
                ),
              ),
              if (manage)
                Builder(
                  builder: (button) => IconButton(
                    tooltip: context.l10n.menuOf(widget.series.name),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    icon: const Icon(Icons.more_vert, size: 20),
                    onPressed: () {
                      final box = button.findRenderObject()! as RenderBox;
                      _openAt(box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                    },
                  ),
                ),
            ],
          ),
          Text(
            widget.footer ?? (widget.series.books == null ? '' : context.l10n.volumeCount(books.length)),
            style: text.bodySmall?.copyWith(height: 1.25),
          ),
        ],
      ),
    );
    if (!manage) return card;
    return MenuAnchor(controller: _menu, menuChildren: SeriesActions.menu(context, widget.series), child: card);
  }

  @override
  void dispose() {
    state.seriesDetailsLoadedEvent.unsubscribe(_update);
    super.dispose();
  }
}
