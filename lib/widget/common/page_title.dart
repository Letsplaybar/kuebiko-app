import 'package:material_ui/material_ui.dart';

/// The large title at the top of a page.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: Text(title, style: Theme.of(context).textTheme.headlineMedium)),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ],
  );
}
