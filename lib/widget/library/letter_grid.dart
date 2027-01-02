import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../cache/storage.dart';
import 'grid_geometry.dart';
import 'sliver_poster_grid.dart';
import 'letter_grid_utils.dart';
import 'letter_bar.dart';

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

  /// The letter chosen in the bar and where that led, until the list is scrolled away from there.
  ({String letter, double offset})? _chosen;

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
    // at the end of the list the row of the letter cannot reach the top; building again keeps the choice
    final chosen = _chosen;
    if (chosen != null && chosen.offset == _controller.offset) {
      _current.value = chosen.letter;
    } else {
      _chosen = null;
      _current.value = widget.letterOf?.call(index);
    }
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
        if (_controller.hasClients) _chosen = (letter: letter, offset: _controller.offset);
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
