import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../cache/storage.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'poster_grid.dart';

/// The letters of the bar: `#` for digits, signs and other scripts, then A to Z.
const letters = ['#', 'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', //
  'T', 'U', 'V', 'W', 'X', 'Y', 'Z'];

const _plain = {
  'Ä': 'A', 'Á': 'A', 'À': 'A', 'Â': 'A', 'Å': 'A', 'Ö': 'O', 'Ó': 'O', 'Ò': 'O', 'Ô': 'O', 'Ø': 'O', //
  'Ü': 'U', 'Ú': 'U', 'Ù': 'U', 'Û': 'U', 'É': 'E', 'È': 'E', 'Ê': 'E', 'Ë': 'E', 'Í': 'I', 'Ì': 'I', 'Î': 'I', //
  'Ï': 'I', 'Ñ': 'N', 'Ç': 'C',
};

/// The letter a title or name stands under: Ärger under A, 7 Seeds and Japanese titles under `#`.
String letterOf(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return '#';
  final first = trimmed[0].toUpperCase();
  final plain = _plain[first] ?? first;
  return letters.contains(plain) ? plain : '#';
}

/// Covers in a grid with a bar of letters at the right edge (#46), and the place in the list kept at an entry, so
/// that a reload or coming back from a book leads there again.
class LetterGrid extends StatefulWidget {
  const LetterGrid({
    super.key,
    required this.headers,
    required this.itemCount,
    required this.itemBuilder,
    this.letterOf,
    this.idOf,
    this.placeKey,
    this.footer = const [],
    this.rowHeight,
  });

  /// Rows of this height, one entry each, instead of covers side by side.
  final double? rowHeight;

  /// Slivers above the grid.
  final List<Widget> headers;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// The letter of an entry in the order of the list; without it there is no bar.
  final String Function(int index)? letterOf;

  /// What the place is kept at, with [placeKey] naming the list.
  final String Function(int index)? idOf;
  final String? placeKey;

  /// Slivers below the grid.
  final List<Widget> footer;

  @override
  State<LetterGrid> createState() => LetterGridState();
}

class LetterGridState extends State<LetterGrid> {
  final _controller = ScrollController();
  final _current = ValueNotifier<String?>(null);
  GridGeometry? _geometry;
  Timer? _save;

  /// The entry to return to, until it was returned to or the list was scrolled.
  String? _restore;
  bool _restoring = false;

  String get _storageKey => 'design.place.${widget.placeKey}';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_scrolled);
    if (widget.placeKey != null && widget.idOf != null) {
      _restoring = true;
      storage.read(key: _storageKey).then((id) {
        _restoring = false;
        if (!mounted || id == null || (_controller.hasClients && _controller.offset > 0)) return;
        _restore = id;
        _tryRestore();
      }, onError: (_) {
        _restoring = false;
      });
    }
  }

  @override
  void didUpdateWidget(LetterGrid old) {
    super.didUpdateWidget(old);
    // the list may arrive after the place was read
    if (_restore != null) _tryRestore();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrolled(save: false));
  }

  @override
  void dispose() {
    _save?.cancel();
    _controller.dispose();
    _current.dispose();
    super.dispose();
  }

  void _tryRestore() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final id = _restore;
      final idOf = widget.idOf;
      if (!mounted || id == null || idOf == null || _geometry == null) return;
      for (var index = 0; index < widget.itemCount; index++) {
        if (idOf(index) == id) {
          _restore = null;
          _jumpToIndex(index);
          return;
        }
      }
    });
  }

  /// The first entry of the first row that is at least half on the screen.
  int? get _firstVisible {
    final geometry = _geometry;
    if (geometry == null || !_controller.hasClients || widget.itemCount == 0) return null;
    final row = ((_controller.offset - geometry.top + geometry.rowExtent / 2) / geometry.rowExtent).floor();
    return (max(0, row) * geometry.columns).clamp(0, widget.itemCount - 1);
  }

  void _scrolled({bool save = true}) {
    if (!mounted) return;
    final index = _firstVisible;
    if (index == null) return;
    _current.value = widget.letterOf?.call(index);
    final idOf = widget.idOf;
    if (!save || widget.placeKey == null || idOf == null || _restoring) return;
    // scrolled by hand: the place read before does not count any more
    _restore = null;
    _save?.cancel();
    final id = idOf(index);
    _save = Timer(const Duration(milliseconds: 400), () => storage.write(key: _storageKey, value: id));
  }

  void _jumpToIndex(int index) {
    final geometry = _geometry;
    if (geometry == null || !_controller.hasClients) return;
    final row = index ~/ geometry.columns;
    final target = index == 0 ? 0.0 : geometry.top + row * geometry.rowExtent;
    _controller.jumpTo(min(target, _controller.position.maxScrollExtent));
  }

  /// To the first entry with [letter]; nothing for a letter without entries.
  void jumpTo(String letter) {
    final letterOf = widget.letterOf;
    if (letterOf == null) return;
    for (var index = 0; index < widget.itemCount; index++) {
      if (letterOf(index) == letter) {
        _jumpToIndex(index);
        // at the end of the list the row cannot reach the top; the letter chosen stays marked
        _current.value = letter;
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final letterOf = widget.letterOf;
    final present = letterOf == null ? const <String>{} : {for (var i = 0; i < widget.itemCount; i++) letterOf(i)};
    final scroll = CustomScrollView(
      controller: _controller,
      slivers: [
        ...widget.headers,
        if (widget.rowHeight case final height?)
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 48),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                _geometry = GridGeometry(top: constraints.precedingScrollExtent, columns: 1, rowExtent: height);
                return SliverFixedExtentList(
                  itemExtent: height,
                  delegate: SliverChildBuilderDelegate(widget.itemBuilder, childCount: widget.itemCount),
                );
              },
            ),
          )
        else
          SliverPosterGrid(
            itemCount: widget.itemCount,
            itemBuilder: widget.itemBuilder,
            onLayout: (geometry) => _geometry = geometry,
          ),
        ...widget.footer,
      ],
    );
    if (letterOf == null || widget.itemCount == 0) return scroll;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: scroll),
        LetterBar(current: _current, present: present, onLetter: jumpTo),
      ],
    );
  }
}

/// `#` and A to Z beside the list. Letters without entries are pale; a tap or a finger moving along jumps.
class LetterBar extends StatelessWidget {
  const LetterBar({super.key, required this.current, required this.present, required this.onLetter});

  final ValueListenable<String?> current;
  final Set<String> present;
  final ValueChanged<String> onLetter;

  @override
  Widget build(BuildContext context) {
    final colors = KuebikoColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final compact = Dimens.isCompact(context);
    return Semantics(
      label: context.l10n.letterBar,
      container: true,
      child: SizedBox(
        width: compact ? 22 : 28,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: LayoutBuilder(
            builder: (context, box) {
              final cell = box.maxHeight / letters.length;
              void at(double dy) {
                final letter = letters[(dy / cell).floor().clamp(0, letters.length - 1)];
                if (present.contains(letter)) onLetter(letter);
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => at(details.localPosition.dy),
                onVerticalDragUpdate: (details) => at(details.localPosition.dy),
                child: ValueListenableBuilder<String?>(
                  valueListenable: current,
                  builder: (context, now, _) => Column(
                    children: [
                      for (final letter in letters)
                        SizedBox(
                          height: cell,
                          child: Center(
                            child: Semantics(
                              button: present.contains(letter),
                              selected: letter == now,
                              child: Text(
                                letter,
                                style: TextStyle(
                                  fontSize: min(12, cell * .8),
                                  height: 1,
                                  fontWeight: letter == now ? FontWeight.w800 : FontWeight.w500,
                                  color: letter == now
                                      ? colors.accentText
                                      : present.contains(letter)
                                      ? scheme.onSurface
                                      : colors.muted.withValues(alpha: .35),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
