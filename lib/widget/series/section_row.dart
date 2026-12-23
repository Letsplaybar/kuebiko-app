import 'package:material_ui/material_ui.dart';

import '../../theme/dimens.dart';

/// A titled row that scrolls sideways; without children it takes no space.
class SectionRow extends StatelessWidget {
  const SectionRow({super.key, required this.title, required this.height, required this.children});

  final String title;
  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final gutter = Dimens.gutter(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          SizedBox(
            height: height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: gutter),
              itemCount: children.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (_, i) => children[i],
            ),
          ),
        ],
      ),
    );
  }
}
