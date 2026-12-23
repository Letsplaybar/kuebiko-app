import 'package:material_ui/material_ui.dart';

import '../../theme/dimens.dart';
import '../book/book_card.dart';
import '../cover/cover.dart';
import 'grid_geometry.dart';

/// Covers side by side, as many as fit.
class SliverPosterGrid extends StatelessWidget {
  const SliverPosterGrid({super.key, required this.itemCount, required this.itemBuilder, this.onLayout});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Told during layout, for jumps to an entry.
  final ValueChanged<GridGeometry>? onLayout;

  @override
  Widget build(BuildContext context) {
    final compact = Dimens.isCompact(context);
    final gutter = Dimens.gutter(context);
    final gap = compact ? 12.0 : 20.0;
    final textHeight = BookCard.textHeight(context);
    const top = 8.0;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(gutter, top, gutter, 48),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.crossAxisExtent;
          final columns = ((available + gap) / ((compact ? 112 : 160) + gap)).floor().clamp(2, 14);
          final width = (available - gap * (columns - 1)) / columns;
          final extent = width / Cover.aspectRatio + textHeight;
          onLayout?.call(
            GridGeometry(top: constraints.precedingScrollExtent, columns: columns, rowExtent: extent + 12),
          );
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: gap,
              mainAxisSpacing: 12,
              mainAxisExtent: extent,
            ),
            delegate: SliverChildBuilderDelegate(itemBuilder, childCount: itemCount),
          );
        },
      ),
    );
  }
}
