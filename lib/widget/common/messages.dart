import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../generated/i18n/app_localizations.dart';
import '../../l10n.dart';

class Messages {
  Messages(BuildContext context)
    : l10n = context.l10n,
      _messenger = ScaffoldMessenger.of(context),
      _router = GoRouter.maybeOf(context);

  final AppLocalizations l10n;
  final ScaffoldMessengerState _messenger;
  final GoRouter? _router;

  void show(String text, {bool tasks = false}) {
    if (!_messenger.mounted) return;
    _messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          persist: false,
          action: tasks ? SnackBarAction(label: l10n.tasks, onPressed: () => _router?.go('/tasks')) : null,
        ),
      );
  }
}
