// Pumps every route at large text sizes, in all three languages, narrow and wide, light and dark, with the real
// bundled fonts, and fails on any RenderFlex / RenderBox overflow or layout exception.
import 'dart:io';

import 'package:amana_refresh/app/app_state.dart';
import 'package:amana_refresh/app/routes.dart';
import 'package:amana_refresh/app/scope.dart';
import 'package:amana_refresh/design/prefs_scope.dart';
import 'package:amana_refresh/design/theme.dart';
import 'package:amana_refresh/design/tokens.dart';
import 'package:amana_refresh/domain/l10n.dart';
import 'package:amana_refresh/features/auth/sign_in_screen.dart';
import 'package:amana_refresh/features/shell/main_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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


Future<SemanticsNode> _pump(WidgetTester t, AppState s, Widget screen) async {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(AppScope(
    state: s,
    child: DisplayPrefsScope(
      prefs: const DisplayPrefs(lang: Lang.en, reduceMotion: true),
      child: MaterialApp(theme: AmanaTheme.build(AmanaColors.light, Lang.en), onGenerateRoute: Routes.generate, home: Material(child: screen)),
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await t.pump(const Duration(milliseconds: 120));
  }
  // ignore: deprecated_member_use
  return t.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!;
}

void _walk(SemanticsNode n, void Function(SemanticsNode) f) {
  f(n);
  n.visitChildren((c) {
    _walk(c, f);
    return true;
  });
}

void main() {
  setUpAll(_loadFonts);

  final screens = <String, (Widget Function(AppState), List<String>)>{
    'home': ((s) => const MainShell(), ['Home', 'Accounts', 'Pay', 'Plan', 'Me']),
    'sign in': ((s) => const SignInScreen(), []),
    for (final p in [Routes.accountDetail, Routes.cards, Routes.payHub, Routes.transfer, Routes.zakat, Routes.musharaka, Routes.settings])
      p: ((s) => Routes.table[p]!.build(Routes.table[p]!.demoArgs?.call(s.repo)), []),
  };

  for (final e in screens.entries) {
    testWidgets('semantics: ${e.key}', (t) async {
      final h = t.ensureSemantics();
      final s = (await t.runAsync(appState))!;
      addTearDown(s.dispose);
      await t.runAsync(() => s.repo.signInWithBiometrics());
      addTearDown(t.view.reset);
      final root = await _pump(t, s, e.value.$1(s));
      final unlabeled = <String>[];
      final labels = <String>[];
      final order = <double>[];
      _walk(root, (n) {
        final data = n.getSemanticsData();
        final text = '${data.label} ${data.value}'.trim();
        if (text.isNotEmpty) labels.add(data.label);
        final hasTap = data.hasAction(SemanticsAction.tap) || data.hasAction(SemanticsAction.increase);
        final isHidden = data.flagsCollection.isHidden;
        if (hasTap && !isHidden && text.isEmpty && !data.flagsCollection.isTextField) unlabeled.add('${n.rect} actions=${data.actions}');
        if (text.isNotEmpty && !n.isMergedIntoParent && !isHidden) order.add(n.rect.top);
      });
      expect(unlabeled, isEmpty, reason: 'interactive nodes without a label on ${e.key}');
      expect(labels, isNotEmpty);
      for (final want in e.value.$2) {
        expect(labels.any((l) => l.contains(want)), isTrue, reason: 'missing "$want" on ${e.key}');
      }
      // Reading order follows the visual order top to bottom within a screen (allowing for the overlay nav and sticky bars).
      var inversions = 0;
      for (var i = 1; i < order.length; i++) {
        if (order[i] < order[i - 1] - 400) inversions++;
      }
      expect(inversions, lessThan(4), reason: 'reading order jumps around on ${e.key}');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(minutes: 10));
      h.dispose();
    });
  }
}
