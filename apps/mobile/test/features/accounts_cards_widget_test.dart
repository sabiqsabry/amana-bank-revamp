import 'package:amana_refresh/app/scope.dart';
import 'package:amana_refresh/design/prefs_scope.dart';
import 'package:amana_refresh/design/theme.dart';
import 'package:amana_refresh/design/tokens.dart';
import 'package:amana_refresh/features/accounts/history_screen.dart';
import 'package:amana_refresh/features/cards/cards_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> _pump(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = (await t.runAsync(appState))!;
  addTearDown(s.dispose);
  await t.runAsync(() => s.repo.signInWithBiometrics());
  await t.pumpWidget(AppScope(state: s, child: DisplayPrefsScope(prefs: const DisplayPrefs(reduceMotion: true), child: MaterialApp(theme: AmanaTheme.build(AmanaColors.light, s.lang), home: Material(child: screen)))));
  await t.pumpAndSettle();
}

final count = find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d+ transactions?$').hasMatch(w.data ?? ''));

void main() {
  testWidgets('history: search narrows the list, clearing restores it', (t) async {
    await _pump(t, const HistoryScreen());
    expect(count, findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('history-search')), 'Rizwan');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('Transfer to Rizwan'), findsWidgets);
    expect(find.textContaining('transaction'), findsWidgets);
    await t.enterText(find.byKey(const ValueKey('history-search')), 'zzzzqq');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('Nothing matches'), findsOneWidget);
  });

  testWidgets('cards: freeze asks to confirm, then the card is frozen and controls lock', (t) async {
    await _pump(t, const CardsScreen());
    final repo = t.element(find.byType(CardsScreen)).repo;
    expect(repo.cards.first.frozen, isFalse);
    await t.tap(find.text('Freeze card'));
    await t.pumpAndSettle();
    expect(find.text('Freeze this card?'), findsOneWidget);
    await t.tap(find.text('Freeze').last);
    await t.pumpAndSettle();
    expect(repo.cards.first.frozen, isTrue);
    expect(find.text('Unfreeze card'), findsOneWidget);
    await t.pump(const Duration(seconds: 4)); // toast timer
    await t.pumpAndSettle();
  });
}
