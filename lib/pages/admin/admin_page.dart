import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../theme/dimens.dart';
import '../../widget/common/page_title.dart';

/// Title and content in a readable width.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.backTo,
    this.maxWidth = 820,
  });

  final String title;
  final Widget? trailing;
  final List<Widget> children;

  /// The page above this one and its name.
  final (String, String)? backTo;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final gutter = Dimens.gutter(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, backTo == null ? 28 : 14, gutter, 48),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (backTo case (final path, final label))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 10)),
                    onPressed: () => context.canPop() ? context.pop() : context.go(path),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: Text(label),
                  ),
                ),
              // the button moves below the title where there is no room
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [PageTitle(title), ?trailing],
              ),
              const SizedBox(height: 16),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
