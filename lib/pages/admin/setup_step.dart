import '../../generated/i18n/app_localizations.dart';

enum SetupStep { token, connections, admin, server, finish }

/// Title and introduction of a step.
(String title, String intro) describeSetupStep(AppLocalizations l, SetupStep step) => switch (step) {
  SetupStep.token => (l.setupToken, l.setupTokenIntro),
  SetupStep.connections => (l.connections, l.connectionsIntro),
  SetupStep.admin => (l.setupAccount, l.setupAccountIntro),
  SetupStep.server => (l.server, l.setupServerIntro),
  SetupStep.finish => (l.setupOverview, l.setupOverviewIntro),
};
