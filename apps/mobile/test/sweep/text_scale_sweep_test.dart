// Pumps every route at large text sizes, in all three languages, narrow and wide, light and dark, with the real
// bundled fonts, and fails on any RenderFlex / RenderBox overflow or layout exception.
import 'dart:io';

import 'package:amana_refresh/app/app_state.dart';
import 'package:amana_refresh/app/routes.dart';
import 'package:amana_refresh/app/scope.dart';
import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/design/prefs_scope.dart';
import 'package:amana_refresh/design/theme.dart';
import 'package:amana_refresh/design/tokens.dart';
import 'package:amana_refresh/domain/l10n.dart';
import 'package:amana_refresh/domain/rules.dart';
import 'package:amana_refresh/features/auth/onboarding_screen.dart';
import 'package:amana_refresh/features/auth/sign_in_screen.dart';
import 'package:amana_refresh/features/me/status_screens.dart';
import 'package:amana_refresh/features/pay/pay_flow.dart';
import 'package:amana_refresh/features/shell/main_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const _fonts = {
  'IBMPlexSans': ['IBMPlexSans-Regular', 'IBMPlexSans-Medium', 'IBMPlexSans-SemiBold'],
  'IBMPlexMono': ['IBMPlexMono-Regular'],
  'NotoSansSinhala': ['NotoSansSinhala-Regular', 'NotoSansSinhala-SemiBold'],
  'NotoSansTamil': ['NotoSansTamil-Regular', 'NotoSansTamil-SemiBold'],
};

Future<void> _loadFonts() async {
  for (final e in _fonts.entries) {
    final l = FontLoader(e.key);
    for (final f in e.value) {
      final bytes = File('assets/shared/fonts/ttf/$f.ttf').readAsBytesSync();
      l.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(bytes))));
    }
    await l.load();
  }
}

class _Combo {
  const _Combo(this.lang, this.scale, {this.dark = false, this.width = 390, this.height = 844});
  final Lang lang;
  final double scale;
  final bool dark;
  final double width, height;
  @override
  String toString() => '${lang.name} ${(scale * 100).round()}% ${dark ? 'dark' : 'light'} ${width.round()}x${height.round()}';
}

const _combos = [
  _Combo(Lang.en, 1.3),
  _Combo(Lang.en, 2.0),
  _Combo(Lang.si, 1.3),
  _Combo(Lang.si, 2.0),
  _Combo(Lang.ta, 1.3),
  _Combo(Lang.ta, 2.0),
  _Combo(Lang.en, 2.0, dark: true),
  _Combo(Lang.si, 1.3, dark: true),
  _Combo(Lang.ta, 1.3, dark: true),
  // narrow phone, tablet portrait and landscape
  _Combo(Lang.en, 1.3, width: 320, height: 640),
  _Combo(Lang.si, 1.3, width: 320, height: 640),
  _Combo(Lang.ta, 1.3, width: 320, height: 640),
  _Combo(Lang.en, 1.0, width: 768, height: 1024),
  _Combo(Lang.en, 1.3, width: 1024, height: 768),
];

String _where(FlutterErrorDetails d) {
  final s = d.toDiagnosticsNode().toStringDeep();
  final first = d.exception.toString().split('\n').first;
  // Prefer the nearest frame in our own code: "Row Row:file:///.../lib/features/x.dart:12:34".
  final m = RegExp(r'(\w+) \w+:file:///\S*?/lib/(\S+?\.dart):(\d+)').firstMatch(s) ?? RegExp(r'file:///\S*?/lib/(\S+?\.dart):(\d+)').firstMatch(s);
  if (m == null) return first;
  final loc = m.groupCount == 3 ? '${m.group(1)} ${m.group(2)}:${m.group(3)}' : '${m.group(1)}:${m.group(2)}';
  return '$first @ $loc';
}

Future<List<String>> _pumpRoute(WidgetTester t, AppState s, Widget Function() build, _Combo c) async {
  s.setLang(c.lang);
  t.view.physicalSize = Size(c.width * 3, c.height * 3);
  t.view.devicePixelRatio = 3;
  final errors = <String>[];
  final prev = FlutterError.onError;
  FlutterError.onError = (d) => errors.add(_where(d));
  try {
    await t.pumpWidget(AppScope(
      state: s,
      child: DisplayPrefsScope(
        prefs: DisplayPrefs(lang: c.lang, reduceMotion: true),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AmanaTheme.build(AmanaColors.light, c.lang),
          darkTheme: AmanaTheme.build(AmanaColors.dark, c.lang),
          themeMode: c.dark ? ThemeMode.dark : ThemeMode.light,
          onGenerateRoute: Routes.generate,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(c.scale)), child: Material(type: MaterialType.transparency, child: child!));
          },
          home: Builder(builder: (_) => build()),
        ),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await t.pump(const Duration(milliseconds: 120));
    }
    // Scroll to the bottom as well: slivers only lay out what is near the viewport.
    final scrollables = find.byType(Scrollable);
    if (scrollables.evaluate().isNotEmpty) {
      for (var i = 0; i < 4; i++) {
        try {
          await t.drag(scrollables.first, const Offset(0, -700), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 100));
        } catch (_) {}
      }
    }
  } finally {
    FlutterError.onError = prev;
  }
  t.takeException();
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 10)); // let idle/auto-lock timers fire and clear
  return errors;
}

void main() {
  setUpAll(_loadFonts);

  Future<(AppState, TransferDraft, String)> boot(WidgetTester t) async {
    final s = (await t.runAsync(appState))!;
    addTearDown(s.dispose);
    await t.runAsync(() => s.repo.signInWithBiometrics());
    addTearDown(t.view.reset);
    final draft = TransferDraft(id: 'sweep-review', kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: 2500000, payeeId: 'pay-1', purpose: 'Family support');
    final okDraft = TransferDraft(id: 'sweep-ok', kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: 2500000, payeeId: 'pay-1', purpose: 'Family support');
    PayFlow.setExtras('sweep-ok', const PayExtras());
    final o = await t.runAsync(() => PayFlow.authorise(s.repo, okDraft, '123456'));
    return (s, draft, o!.id);
  }

  final screens = <String, Widget Function(AppState, TransferDraft, String)>{
    'shell (home)': (s, d, o) => const MainShell(),
    'sign in': (s, d, o) => const SignInScreen(),
    'onboarding': (s, d, o) => const OnboardingScreen(),
    'status offline': (s, d, o) => const StatusScreen(kind: StatusKind.offline),
    'status expired': (s, d, o) => const StatusScreen(kind: StatusKind.expired),
  };

  for (final e in screens.entries) {
    testWidgets('no overflow: ${e.key}', (t) async {
      final (s, d, o) = await boot(t);
      final problems = <String>[];
      for (final c in _combos) {
        for (final err in await _pumpRoute(t, s, () => e.value(s, d, o), c)) {
          problems.add('$c: $err');
        }
      }
      expect(problems.toSet().toList(), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  for (final path in Routes.table.keys) {
    testWidgets('no overflow: $path', (t) async {
      final (s, d, o) = await boot(t);
      final def = Routes.table[path]!;
      Object? args = def.demoArgs?.call(s.repo);
      if (path == Routes.review) args = d;
      if (path == Routes.result) args = o;
      if (path == Routes.status) args = StatusKind.notFound;
      final problems = <String>[];
      for (final c in _combos) {
        for (final err in await _pumpRoute(t, s, () => def.build(args), c)) {
          problems.add('$c: $err');
        }
      }
      expect(problems.toSet().toList(), isEmpty, reason: '${problems.length} overflow reports on $path');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
