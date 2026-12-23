import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n.dart';

/// Explains how to register the OAuth application at a provider: a link to the place
/// where it is created and the redirect URL to copy into it.
class OAuthApplicationHint extends StatelessWidget {
  const OAuthApplicationHint({super.key, required this.hint, required this.registerUrl, required this.redirectUrl});

  final String hint;

  /// Where the application is created at the provider.
  final String registerUrl;

  /// The address the provider sends the user back to, empty if the server does not know it yet.
  final String redirectUrl;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(hint, style: text.bodySmall),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => launchUrl(Uri.parse(registerUrl), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: Text(l.openAt(Uri.parse(registerUrl).host)),
          ),
        ),
        if (redirectUrl.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: SelectableText.rich(
                  TextSpan(children: [
                    TextSpan(text: '${l.redirectUrl}: ', style: text.bodySmall),
                    TextSpan(text: redirectUrl, style: text.bodySmall?.copyWith(fontFamily: 'monospace')),
                  ]),
                ),
              ),
              IconButton(
                tooltip: l.copy,
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: redirectUrl));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.redirectUrlCopied)));
                  }
                },
              ),
            ],
          ),
      ],
    );
  }
}
