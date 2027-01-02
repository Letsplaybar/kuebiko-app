import 'dart:ui';

import 'package:event/event.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import 'cache/storage.dart';
import 'data/app_phase.dart';
import 'data/app_state.dart';
import 'generated/i18n/app_localizations.dart';
import 'router.dart';
import 'services/reader/reader_cache.dart';
import 'theme/kuebiko_theme.dart';
import 'url_strategy.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  // opened books appear in the address bar, so a reload stays on the page
  GoRouter.optionURLReflectsImperativeAPIs = true;
  await setupSettings();
  initServices();
  final AppState state = AppState();
  GetIt.instance.registerSingleton(state);
  runApp(KuebikoApp(state: state));
  await state.start();
}

void initServices() {
  if (!GetIt.instance.isRegistered<ReaderCacheService>()) {
    GetIt.instance.registerLazySingleton(() => ReaderCacheService());
  }
}

class KuebikoApp extends StatefulWidget {
  const KuebikoApp({super.key, required this.state, this.initialLocation, this.locale});

  final AppState state;
  final String? initialLocation;

  /// The language of the device unless it is set.
  final Locale? locale;

  @override
  State<KuebikoApp> createState() => _KuebikoAppState();
}

class _KuebikoAppState extends State<KuebikoApp> {
  late final _router = createRouter(widget.state, initialLocation: widget.initialLocation);

  @override
  void initState() {
    super.initState();
    widget.state.appPhaseChangedEvent.subscribe(_onPhaseChanged);
    widget.state.themeModeChangedEvent.subscribe(_onThemeModeChanged);
  }

  void _onThemeModeChanged(Value<ThemeMode>? mode) {
    setState(() {});
  }

  void _onPhaseChanged(Value<AppPhase> phase) {
    setState(() {});
    // the redirect runs again: to the setup, the login or the choice of a server
    _router.refresh();
  }

  @override
  void dispose() {
    widget.state.appPhaseChangedEvent.unsubscribe(_onPhaseChanged);
    widget.state.themeModeChangedEvent.unsubscribe(_onThemeModeChanged);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Kuebiko',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _DragEverywhere(),
      theme: KuebikoTheme.light,
      darkTheme: KuebikoTheme.dark,
      themeMode: widget.state.themeMode,
      locale: widget.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: _router,
      builder: (context, child) => widget.state.phase == AppPhase.starting
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : child!,
    );
  }
}

/// Rows can be dragged with the mouse, too, not only with a finger.
class _DragEverywhere extends MaterialScrollBehavior {
  const _DragEverywhere();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
