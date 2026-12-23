import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../enum/page_side.dart';
import 'page_fold.dart';
import 'page_clip.dart';
import 'page_shadows.dart';
import 'page_curl.dart';
import 'page_spine.dart';
import 'page_crease.dart';

/// Shows pages like a book: the paper curls, follows the finger and shows its back. With [spread]
/// two pages lie side by side and a leaf turns over the spine.
///
/// Everything is calculated for a book that reads from left to right. With [rightToLeft] the whole
/// picture is mirrored and each page is mirrored back.
class PageTurner extends StatefulWidget {
  const PageTurner({
    super.key,
    required this.page,
    required this.pageCount,
    required this.onPage,
    required this.onTapMiddle,
    required this.builder,
    required this.paper,
    this.spread = false,
    this.rightToLeft = false,
    this.aspectOf,
    this.sideOf,
    this.onPastEnd,
  });

  final int page;
  final int pageCount;
  final ValueChanged<int> onPage;

  /// The edges turn the page, the middle is free for the surface around.
  final VoidCallback onTapMiddle;

  /// The content of a page; it gets the size of one page.
  final Widget Function(BuildContext context, int page) builder;
  final Color paper;
  final bool spread;
  final bool rightToLeft;

  /// Width by height of a page, for pages that are pictures. Only the picture is the sheet then: what
  /// is around it stays where it is. Without it a page takes all the room.
  final double Function(int page)? aspectOf;

  /// Where a picture lies in a spread. If no page has a side, the first and the last one lie alone,
  /// like the covers of a closed book.
  final PageSide? Function(int page)? sideOf;

  /// Turning on from the last page, by tap, swipe, key or wheel (#40).
  final VoidCallback? onPastEnd;

  @override
  State<PageTurner> createState() => PageTurnerState();
}

class PageTurnerState extends State<PageTurner> with SingleTickerProviderStateMixin {
  /// 0: the leaf lies flat, 1: it is turned over.
  late final _turn = AnimationController(vsync: this);

  /// `null` while no leaf moves.
  bool? _forward;
  bool _fromTop = false;
  bool _dragging = false;
  bool _pastEnd = false;
  double _dragged = 0;
  double _leafWidth = 1;

  /// Ahead of `widget.page` until the next build, which matters for fast taps.
  late int _page = widget.page;

  @override
  void didUpdateWidget(PageTurner old) {
    super.didUpdateWidget(old);
    _spreads = _arrange();
    _page = widget.page;
  }

  /// What is visible together: one or two pages in the order of reading.
  late List<List<int>> _spreads = _arrange();

  bool get _pictures => widget.aspectOf != null;

  List<List<int>> _arrange() {
    final count = widget.pageCount;
    if (!widget.spread) {
      return [
        for (var page = 1; page <= count; page++) [page],
      ];
    }
    final sides = [
      for (var page = 1; page <= count; page++) _pictures ? widget.sideOf?.call(page) : null,
    ];
    if (_pictures && sides.every((side) => side == null)) sides.first = sides.last = PageSide.center;
    final firstSide = widget.rightToLeft ? PageSide.right : PageSide.left;
    final result = <List<int>>[];
    // whether the last spread still has room for its second page
    var open = false;
    for (final (index, side) in sides.indexed) {
      if (open && (side == null || (side != PageSide.center && side != firstSide))) {
        result.last.add(index + 1);
        open = false;
      } else {
        result.add([index + 1]);
        open = side == null || side == firstSide;
      }
    }
    return result;
  }

  /// Index of the visible spread.
  int get _index => max(0, _spreads.indexWhere((pages) => pages.contains(_page)));

  bool _possible(bool forward) => forward ? _index + 1 < _spreads.length : _index > 0;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void next() => _start(true);
  void previous() => _start(false);

  void _start(bool forward) {
    _settle();
    if (!_possible(forward)) {
      if (forward) widget.onPastEnd?.call();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) return _arrive(forward);
    setState(() {
      _forward = forward;
      _fromTop = false;
    });
    _turn.value = forward ? 0 : 1;
    _release(complete: true);
  }

  /// Ends a running turn at once, so that fast taps are not lost.
  void _settle() {
    final forward = _forward;
    if (forward == null) return;
    _turn.stop();
    _forward = null;
    if (_completing) _arrive(forward);
    _completing = false;
  }

  bool _completing = false;

  void _arrive(bool forward) {
    final pages = _spreads[(_index + (forward ? 1 : -1)).clamp(0, _spreads.length - 1)];
    // the last spread counts as read to the end
    _page = pages.last == widget.pageCount ? pages.last : pages.first;
    widget.onPage(_page);
  }

  Future<void> _release({required bool complete}) async {
    final forward = _forward!;
    _completing = complete;
    final target = forward == complete ? 1.0 : 0.0;
    final rest = (target - _turn.value).abs();
    try {
      await _turn
          .animateTo(
            target,
            duration: Duration(milliseconds: 180 + (420 * rest).round()),
            curve: rest > .8 ? Curves.easeInOutSine : Curves.easeOutSine,
          )
          .orCancel;
    } on TickerCanceled {
      return; // another turn took over
    }
    if (!mounted) return;
    setState(() => _forward = null);
    _completing = false;
    if (complete) _arrive(forward);
  }

  void _dragStart(DragStartDetails details, double height) {
    _settle();
    _dragging = true;
    _dragged = 0;
    _fromTop = details.localPosition.dy < height / 3;
  }

  void _dragUpdate(DragUpdateDetails details) {
    // distance towards the next page
    _dragged += widget.rightToLeft ? details.delta.dx : -details.delta.dx;
    if (_forward == null) {
      // on the last page a swipe onwards asks for what comes after the book
      _pastEnd = _dragged > 48 && !_possible(true);
      if (_dragged == 0 || !_possible(_dragged > 0)) return;
      setState(() => _forward = _dragged > 0);
    }
    // the corner of the paper stays at the finger
    final corner = _forward!
        ? _leafWidth - max(0, _dragged)
        : -_leafWidth + max(0, -_dragged) * (widget.spread ? 1 : 1.6);
    _turn.value = acos((corner / _leafWidth).clamp(-1, 1)) / pi;
  }

  void _dragEnd(double velocity) {
    // a tap also cancels a drag, which must not stop the turn it started
    if (!_dragging) return;
    _dragging = false;
    final forward = _forward;
    if (forward == null) {
      if (_pastEnd) widget.onPastEnd?.call();
      _pastEnd = false;
      return;
    }
    final speed = (widget.rightToLeft ? velocity : -velocity) * (forward ? 1 : -1);
    final turned = forward ? _turn.value : 1 - _turn.value;
    _release(complete: speed > 250 || (turned > .3 && speed > -250));
  }

  void _tap(TapUpDetails details, double width) {
    final part = details.localPosition.dx / width;
    if (part >= .28 && part <= .72) return widget.onTapMiddle();
    _start((part > .72) != widget.rightToLeft);
  }

  /// A picture that has the spread for itself. It lies in the middle, and is the back of the leaf that
  /// brings it and the front of the one that takes it away.
  bool _alone(List<int> pages) => widget.spread && _pictures && pages.length == 1;

  /// Where the sheet of a page lies in its half of the book. Both sheets of a spread touch the spine.
  Rect _sheetOf(int? page, Size leaf, {bool atLeft = false, bool alone = false}) {
    if (!_pictures || page == null) return Offset.zero & leaf;
    final aspect = widget.aspectOf!(page);
    // a drawing over two pages gets the room of two
    final width = min(leaf.width * (alone ? 2 : 1), leaf.height * aspect);
    final height = width / aspect;
    final free = leaf.width - width;
    final left = !widget.spread ? free / 2 : (atLeft ? free : 0.0);
    return Rect.fromLTWH(left, (leaf.height - height) / 2, width, height);
  }

  /// The sheet of a page in a box whose corner is [corner] in its half of the book.
  Widget _paperOf(int? page, Size leaf, {bool atLeft = false, bool alone = false, Offset corner = Offset.zero}) {
    if (page == null && _pictures) return const SizedBox.expand();
    Widget content = page == null ? const SizedBox.expand() : widget.builder(context, page);
    if (widget.rightToLeft) content = Transform.flip(flipX: true, child: content);
    if (widget.spread && _pictures && !alone) {
      content = CustomPaint(foregroundPainter: PageCrease(atRight: atLeft), child: content);
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fromRect(
          rect: _sheetOf(page, leaf, atLeft: atLeft, alone: alone).shift(-corner),
          child: RepaintBoundary(key: ValueKey(page), child: ColoredBox(color: widget.paper, child: content)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final pages = widget.spread ? 2 : 1;
        final leaf = Size(size.width / pages, size.height);
        Widget book = ClipRect(
          child: AnimatedBuilder(animation: _turn, builder: (context, _) => _book(leaf)),
        );
        if (widget.rightToLeft) book = Transform.flip(flipX: true, child: book);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _tap(details, size.width),
          onHorizontalDragStart: (details) => _dragStart(details, size.height),
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: (details) => _dragEnd(details.primaryVelocity ?? 0),
          onHorizontalDragCancel: () => _dragEnd(0),
          child: Center(
            child: SizedBox(width: leaf.width * pages, height: leaf.height, child: book),
          ),
        );
      },
    );
  }

  Widget _book(Size leaf) {
    final forward = _forward;
    final spread = widget.spread;
    // before the leaf turns, and after it
    final before = _spreads[_index - (forward == false ? 1 : 0)];
    final after = forward == null ? null : _spreads[_spreads.indexOf(before) + 1];
    final alone = _alone(before);
    final half = spread ? leaf.width : 0.0;

    Widget at(double x, Widget child, [Rect? area]) =>
        Positioned.fromRect(rect: (area ?? Offset.zero & leaf).translate(x, 0), child: child);

    // below the moving leaf, which covers the middle of the book
    final spine = Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: PageSpine(dark: widget.paper.computeLuminance() < .2)),
      ),
    );
    final layers = <Widget>[if (spread && !alone) at(0, _paperOf(before.first, leaf, atLeft: true))];
    final front = spread && !alone ? before.elementAtOrNull(1) : before.first;
    var area = _sheetOf(front, leaf, alone: alone);
    var shift = alone ? -area.width / 2 : 0.0;
    if (after == null) {
      layers.add(at(half, _paperOf(front, leaf, alone: alone)));
      if (spread && !_pictures) layers.add(spine);
    } else {
      final arrives = _alone(after);
      if (spread) {
        // both sides of the leaf fit into it, also when one picture is larger
        final back = _sheetOf(after.first, leaf, atLeft: true, alone: arrives);
        final sheet = front == null && _pictures ? back : area;
        area = Rect.fromLTWH(
          0,
          min(sheet.top, back.top),
          max(sheet.width, back.width),
          max(sheet.height, back.height),
        );
        // a closed book lies in the middle and moves aside while it is opened
        final moved = (1 - cos(pi * _turn.value)) / 2;
        shift = shift * (1 - moved) + (arrives ? back.width / 2 : 0) * moved;
      }
      final fold = PageFold(area.size, _turn.value, fromTop: _fromTop);
      final Widget back;
      if (spread) {
        // seen from the other side the leaf ends at the spine on its right
        back = Transform.flip(
          flipX: true,
          child: _paperOf(
            after.first,
            leaf,
            atLeft: true,
            alone: arrives,
            corner: Offset(leaf.width - area.width, area.top),
          ),
        );
      } else {
        // thin paper: the print shines through
        back = Stack(
          fit: StackFit.expand,
          children: [
            _paperOf(front, leaf, corner: area.topLeft),
            ColoredBox(color: widget.paper.withValues(alpha: .86)),
          ],
        );
      }
      layers.addAll([
        if (!arrives) at(half, _paperOf(spread ? after.elementAtOrNull(1) : after.first, leaf)),
        at(
          half,
          ClipPath(
            clipper: PageClip(fold.flat),
            child: _paperOf(front, leaf, alone: alone, corner: area.topLeft),
          ),
          area,
        ),
        if (spread && !_pictures) spine,
        at(half, IgnorePointer(child: CustomPaint(painter: PageShadows(fold))), area),
        at(
          half,
          Transform(
            transform: fold.mirror,
            child: ClipPath(clipper: PageClip(fold.lifted), child: back),
          ),
          area,
        ),
        at(half, IgnorePointer(child: CustomPaint(painter: PageCurl(fold, widget.paper))), area),
      ]);
    }
    _leafWidth = area.width;
    return Transform.translate(
      offset: Offset(shift, 0),
      child: Stack(clipBehavior: Clip.none, children: layers),
    );
  }
}
