import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/library.dart';
import '../../l10n.dart';
import '../../theme/kuebiko_colors.dart';
import '../../data/app_state.dart';

/// Puts a library into the side menu or takes it out.
class PinButton extends StatefulWidget {
  const PinButton({super.key, required this.library});

  final Library library;

  @override
  State<PinButton> createState() => _PinButtonState();
}

class _PinButtonState extends State<PinButton> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // also pinned and unpinned in the side menu
    state.pinsChangedEvent.subscribe(_update);
  }

  void _update(_) {
    setState(() {});
  }

  @override
  void dispose() {
    state.pinsChangedEvent.unsubscribe(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pinned = state.isPinned(widget.library);
    final colors = KuebikoColors.of(context);
    return IconButton(
      tooltip: pinned ? context.l10n.unpin : context.l10n.pin,
      isSelected: pinned,
      color: pinned ? colors.accentText : colors.muted,
      icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
      onPressed: () => state.togglePin(widget.library),
    );
  }
}
