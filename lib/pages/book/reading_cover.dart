import 'package:material_ui/material_ui.dart';

import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../widget/book/book_actions.dart';
import '../../widget/cover/cover.dart';

/// The large cover reads the book like the button next to it (#47); covers in lists and shelves stay as they are.
class ReadingCover extends StatefulWidget {
  const ReadingCover({required this.book});

  final Book book;

  @override
  State<ReadingCover> createState() => _ReadingCoverState();
}

class _ReadingCoverState extends State<ReadingCover> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: BookActions.readLabel(context.l10n, widget.book),
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => BookActions.read(context, widget.book),
      onHover: (hover) => setState(() => _hover = hover),
      onFocusChange: (focus) => setState(() => _hover = focus),
      child: AnimatedScale(
        scale: _hover ? 1.03 : 1,
        duration: const Duration(milliseconds: 120),
        child: Cover(book: widget.book, radius: 8),
      ),
    ),
  );
}
