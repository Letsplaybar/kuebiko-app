import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import 'error_panel.dart';
import 'messages.dart';

void say(BuildContext context, String text, {bool tasks = false}) => Messages(context).show(text, tasks: tasks);

/// Runs [action] and says how it went. Returns whether it worked.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
  bool tasks = false,
  String Function(Object error)? describe,
}) async {
  // the page may be gone when the answer comes
  final messages = Messages(context);
  try {
    await action();
    if (done != null) messages.show(done, tasks: tasks);
    return true;
  } catch (error) {
    messages.show(describe?.call(error) ?? describeError(messages.l10n, error));
    return false;
  }
}

/// Asks before something that cannot be taken back or takes long.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;
