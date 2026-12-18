import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import 'cache/storage.dart';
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
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) => MaterialApp.router(
          title: 'Kuebiko',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _DragEverywhere(),
          theme: KuebikoTheme.light,
          darkTheme: KuebikoTheme.dark,
          themeMode: widget.state.themeMode,
          locale: widget.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
          builder: (context, child) => widget.state.phase == AppPhase.starting
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : child!,
        ),
      ),
    );
  }
}

/// Rows can be dragged with the mouse, too, not only with a finger.
class _DragEverywhere extends MaterialScrollBehavior {
  const _DragEverywhere();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
