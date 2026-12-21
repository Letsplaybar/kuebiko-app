import 'sliver_poster_grid.dart';

/// Where the rows of a [SliverPosterGrid] lie in its scroll view.
class GridGeometry {
  const GridGeometry({required this.top, required this.columns, required this.rowExtent});

  /// Scroll offset of the first row.
  final double top;
  final int columns;

  /// Height of a row with the gap below it.
  final double rowExtent;
}
