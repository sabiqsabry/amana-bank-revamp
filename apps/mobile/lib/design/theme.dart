library;

import 'package:flutter/material.dart';

import '../domain/l10n.dart';
import 'page_transitions.dart';
import 'prefs_scope.dart';
import 'tokens.dart';
import 'type.dart';

abstract final class AmanaTheme {
  static ThemeData build(AmanaColors c, Lang lang) {
    final t = AmanaText(lang, c.ink, c.muted);
    final scheme = ColorScheme(
      brightness: c.isDark ? Brightness.dark : Brightness.light, primary: c.primary, onPrimary: c.onPrimary, secondary: c.primary, onSecondary: c.onPrimary, error: c.error, onError: c.bg,
      surface: c.surface, onSurface: c.ink, outline: c.outline, outlineVariant: c.line, surfaceContainerHighest: c.surfaceAlt,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      dividerColor: c.line,
      visualDensity: VisualDensity.standard,
      textTheme: TextTheme(bodyLarge: t.body, bodyMedium: t.body, bodySmall: t.caption, titleLarge: t.h3, titleMedium: t.bodyStrong, labelLarge: t.button, labelMedium: t.label, labelSmall: t.caption, headlineMedium: t.h2, headlineLarge: t.h1),
      fontFamily: Fonts.ui,
      fontFamilyFallback: Fonts.fallback(lang),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: AmanaPageTransitionsBuilder(),
        TargetPlatform.iOS: AmanaPageTransitionsBuilder(),
        TargetPlatform.macOS: AmanaPageTransitionsBuilder(),
        TargetPlatform.linux: AmanaPageTransitionsBuilder(),
        TargetPlatform.windows: AmanaPageTransitionsBuilder(),
        TargetPlatform.fuchsia: AmanaPageTransitionsBuilder(),
      }),
      textSelectionTheme: TextSelectionThemeData(cursorColor: c.primary, selectionColor: c.primary.withValues(alpha: 0.25), selectionHandleColor: c.primary),
      scrollbarTheme: const ScrollbarThemeData(thumbVisibility: WidgetStatePropertyAll(false)),
      extensions: [c],
    );
  }
}

extension AmanaContext on BuildContext {
  AmanaColors get c => Theme.of(this).extension<AmanaColors>()!;
  Lang get lang => DisplayPrefsScope.of(this).lang;
  AmanaText get t => AmanaText(lang, c.ink, c.muted);
  /// Translate a typed string with per-key English fallback.
  String tr(L10n s) => s.of(lang);
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) == true || DisplayPrefsScope.of(this).reduceMotion;
  bool get hideBalances => DisplayPrefsScope.of(this).hideBalances;
  bool get wide => MediaQuery.sizeOf(this).width >= 700;
}
