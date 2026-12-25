import 'package:amana_refresh/app/scope.dart';
import 'package:amana_refresh/design/prefs_scope.dart';
import 'package:amana_refresh/design/theme.dart';
import 'package:amana_refresh/design/tokens.dart';
import 'package:amana_refresh/features/plan/musharaka_screen.dart';
import 'package:amana_refresh/features/plan/plan_hub_screen.dart';
import 'package:amana_refresh/features/plan/zakat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

Future<void> _pump(WidgetTester t, Widget screen, {double height = 844}) async {
  t.view.physicalSize = Size(390 * 3, height * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = (await t.runAsync(appState))!;
  addTearDown(s.dispose);
  await t.runAsync(() => s.repo.signInWithBiometrics());
  await t.pumpWidget(AppScope(state: s, child: DisplayPrefsScope(prefs: DisplayPrefs(reduceMotion: true), child: MaterialApp(theme: AmanaTheme.build(AmanaColors.light, s.lang), home: Material(child: screen)))));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('plan hub: grouped rows with live status', (t) async {
    await _pump(t, const PlanHubScreen());
    expect(find.text('Plan'), findsWidgets);
    expect(find.text('Zakat'), findsOneWidget);
    expect(find.text('Give'), findsOneWidget);
    expect(find.textContaining('Ramadan in'), findsWidgets);
  });

  testWidgets('zakat: balances are not read until you consent; the result follows the nisab basis', (t) async {
    await _pump(t, const ZakatScreen(), height: 3200);
    expect(find.textContaining('A helper you control'), findsOneWidget);
    expect(find.textContaining('Off. Nothing is read'), findsOneWidget);
    expect(find.textContaining('above the silver nisab'), findsWidgets);
    expect(find.textContaining('2.5 %'), findsWidgets);
    await t.tap(find.text('Gold basis'));
    await t.pumpAndSettle();
    expect(find.textContaining('below the gold nisab'), findsWidgets);
    expect(find.textContaining('nothing is due'), findsWidgets);
    await t.tap(find.text('Silver basis'));
    await t.pumpAndSettle();
    expect(find.textContaining('above the silver nisab'), findsWidgets);
    // Never an automatic deduction: the only action is to choose recipients.
    expect(find.textContaining('Choose who receives'), findsOneWidget);
    await t.tap(find.text('How this was worked out'));
    await t.pumpAndSettle();
    expect(find.textContaining('Total assets'), findsWidgets);
  });

  testWidgets('zakat flow: recipients, review, authorise, then a receipt', (t) async {
    await _pump(t, const ZakatScreen());
    await t.tap(find.textContaining('Choose who receives'));
    await t.pumpAndSettle();
    // The note sits at the end of a long list: scroll to it (slivers only build what is near the viewport).
    await t.scrollUntilVisible(find.textContaining('Illustrative'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Illustrative'), findsWidgets);
    final repo = t.element(find.byType(Scrollable).first).repo;
    final before = repo.recentTransactions(limit: 5000).length;
    final charity = repo.charities.firstWhere((c) => c.zakatEligible);
    await t.tap(find.text(charity.name).first);
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Review LKR'));
    await t.pumpAndSettle();
    expect(repo.recentTransactions(limit: 5000).length, before, reason: 'review alone moves nothing');
    await t.tap(find.textContaining('Authorise LKR'));
    await t.pumpAndSettle();
    expect(find.text('Authorise this payment?'), findsOneWidget);
    expect(repo.recentTransactions(limit: 5000).length, before, reason: 'a second step must be confirmed');
    await t.tap(find.text('Authorise').last);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(repo.recentTransactions(limit: 5000).length, greaterThan(before));
    expect(find.textContaining('Zakat given'), findsWidgets);
  });

  testWidgets('musharaka: the extra-payment simulator shows ownership moving and pays nothing', (t) async {
    await _pump(t, const MusharakaScreen(financingId: 'fin-dm-home'), height: 3600);
    final repo = t.element(find.byType(MusharakaScreen)).repo;
    final txns = repo.recentTransactions(limit: 5000).length;
    expect(find.textContaining('37.5 %'), findsWidgets);
    await t.tap(find.text('1,000,000'));
    await t.pumpAndSettle();
    expect(find.textContaining('Ownership'), findsWidgets);
    expect(find.textContaining('37.5 % →'), findsWidgets);
    expect(repo.recentTransactions(limit: 5000).length, txns);
  });
}
