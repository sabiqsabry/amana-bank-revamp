import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/page_transitions.dart';
import '../design/prefs_scope.dart';
import '../design/theme.dart';
import '../design/tokens.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/me/status_screens.dart';
import '../features/shell/main_shell.dart';
import 'app_state.dart';
import 'routes.dart';
import 'scope.dart';

const double _debugWidth = 0.0 + int.fromEnvironment('AMANA_W');

/// Root widget: theme, language, text scale, reduced motion, offline banner hook, and the auth gate.
class AmanaApp extends StatelessWidget {
  const AmanaApp({super.key, required this.state});
  final AppState state;
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    AppRouteLookup.financing = (id) => state.repo.financing.where((f) => f.id == id).firstOrNull;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return AppScope(
          state: state,
          child: DisplayPrefsScope(
            prefs: state.display,
            child: Builder(builder: (context) {
              final platformDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
              final dark = state.themeMode == ThemeMode.dark || (state.themeMode == ThemeMode.system && platformDark);
              return MaterialApp(
                navigatorKey: navigatorKey,
                title: 'Amãna (concept)',
                debugShowCheckedModeBanner: false,
                themeMode: state.themeMode,
                theme: AmanaTheme.build(AmanaColors.light, state.lang),
                darkTheme: AmanaTheme.build(AmanaColors.dark, state.lang),
                themeAnimationDuration: state.reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
                builder: (context, child) {
                  final mq = MediaQuery.of(context);
                  var scaled = mq.copyWith(textScaler: TextScaler.linear((mq.textScaler.scale(1) * state.textScale.factor).clamp(1.0, 2.2)));
                  // Debug-only width simulation for layout checks: --dart-define=AMANA_W=320
                  if (kDebugMode && _debugWidth > 0 && _debugWidth < mq.size.width) {
                    scaled = scaled.copyWith(size: Size(_debugWidth, mq.size.height), padding: mq.padding.copyWith(left: 0, right: 0));
                    child = Align(alignment: Alignment.topCenter, child: ClipRect(child: SizedBox(width: _debugWidth, child: child)));
                  }
                  return MediaQuery(
                    data: scaled,
                    child: DisplayPrefsScope(prefs: state.display, child: AnnotatedRegion<SystemUiOverlayStyle>(value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent), child: Material(type: MaterialType.transparency, child: child!))),
                  );
                },
                onGenerateRoute: Routes.generate,
                onUnknownRoute: (s) => amanaRoute<dynamic>(const NotFoundScreen(), settings: s),
                home: _Gate(state: state),
              );
            }),
          ),
        );
      },
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final repo = state.repo;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        if (!repo.isAuthenticated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && Navigator.of(context).canPop()) Navigator.of(context).popUntil((r) => r.isFirst);
          });
        }
        final Widget page;
        final String key;
        if (!state.splashDone) {
          page = const SplashScreen();
          key = 'splash';
        } else if (!state.onboarded) {
          page = const OnboardingScreen();
          key = 'onboarding';
        } else if (!repo.isAuthenticated) {
          page = const SignInScreen();
          key = 'signin';
        } else {
          page = const MainShell();
          key = 'shell';
        }
        return AnimatedSwitcher(
          duration: state.reduceMotion ? const Duration(milliseconds: 120) : const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOut,
          child: KeyedSubtree(key: ValueKey(key), child: page),
        );
      },
    );
  }
}
