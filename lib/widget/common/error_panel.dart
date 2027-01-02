import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../data/conversion_failed.dart';
import '../../exceptions/io/ebook_read.dart';
import '../../generated/i18n/app_localizations.dart';
import '../../l10n.dart';
import '../../vendors/j-novel-club/exceptions/invalid_credentials.dart';
import '../../vendors/j-novel-club/exceptions/missing_credentials.dart';
import '../../vendors/j-novel-club/exceptions/too_many_logins.dart';

/// What went wrong, for the user. The messages of the server are shown as they are.
String describeError(AppLocalizations l, Object error) => switch (error) {
  api.ValidationException(:final message?) || api.ConflictException(:final message?) => message,
  api.InvalidKeyException() || api.MissingKeyException() => l.errorForbidden,
  // a token of J-Novel Club that could not be renewed in the background
  InvalidCredentialsException() || MissingCredentialsException() => l.loginExpired,
  TooManyLoginsException() => l.tooManyLogins,
  api.FileNotFoundException() => l.errorNotFound,
  api.ServerMaintenanceModeException() => l.errorMaintenance,
  api.ClientUpgradeNeededException() => l.errorAppOutdated,
  api.ServerUpgradeNeededException() => l.errorServerOutdated,
  ConversionFailed(:final reason) => reason == null ? l.errorConversion : '${l.errorConversion} $reason',
  EbookReadException() => l.errorUnreadable,
  UnimplementedError() => l.errorUnsupported,
  DioException(response: null) => l.errorOffline,
  DioException(:final response?) => l.errorServer('${response.statusCode}'),
  _ => l.errorUnknown('$error'),
};

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 36, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(describeError(context.l10n, error), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: Text(context.l10n.tryAgain)),
          ],
        ),
      ),
    ),
  );
}
