import 'package:amana_refresh/app/scope.dart';
import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/design/components/tappable.dart';
import 'package:amana_refresh/domain/rules.dart';
import 'package:amana_refresh/features/pay/result_screen.dart';
import 'package:amana_refresh/features/pay/review_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

Future<void> pumpScreen(WidgetTester t, Widget Function() build) async {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = (await t.runAsync(appState))!;
  await t.runAsync(() => s.repo.signInWithBiometrics());
  addTearDown(s.dispose);
  await t.pumpWidget(AppScope(state: s, child: host(build(), width: 390)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('review shows fee, rail, arrival, recipient check and balance after; confirm is a two-step', (t) async {
    const d = TransferDraft(id: 'w1', kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: 2500000, payeeId: 'pay-1');
    await pumpScreen(t, () => const ReviewScreen(draft: d));
    for (final l in ['Recipient', 'Name check', 'Rail', 'Fee', 'Arrives', 'Balance after']) {
      expect(find.text(l), findsWidgets, reason: l);
    }
    expect(find.text('CEFTS'), findsWidgets);
    expect(find.textContaining('Within minutes'), findsWidgets);
    expect(find.text('Continue to authorise'), findsOneWidget);
    expect(find.textContaining('Hold'), findsNothing);
    await t.tap(find.text('Continue to authorise'));
    await t.pumpAndSettle();
    expect(find.text('Authorise'), findsWidgets);
    expect(find.textContaining('3 of 3 attempts left'), findsOneWidget);
    expect(find.text('Send LKR 25,000.00'), findsOneWidget);
  });

  testWidgets('review blocks an amount over what you can spend', (t) async {
    const d = TransferDraft(id: 'w2', kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: 49000000, payeeId: 'pay-1');
    await pumpScreen(t, () => const ReviewScreen(draft: d));
    expect(find.textContaining('Not enough free to spend'), findsWidgets);
    final btn = t.widget<Tappable>(find.ancestor(of: find.text('Continue to authorise'), matching: find.byType(Tappable)).first);
    expect(btn.onTap, isNull);
  });

  testWidgets('unknown result: says do not retry, offers a status check, no send-again control', (t) async {
    final s = (await t.runAsync(appState))!;
    await t.runAsync(() => s.repo.signInWithBiometrics());
    const d = TransferDraft(id: 'w3', kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: 1300000, payeeId: 'pay-1');
    final o = (await t.runAsync(() => s.repo.authorise(d, otp: '123456')))!;
    expect(o.isUnknown, isTrue);
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    addTearDown(s.dispose);
    await t.pumpWidget(AppScope(state: s, child: host(const ResultScreen(outcomeId: 'w3'))));
    await t.pumpAndSettle();
    expect(find.text('Money has not been confirmed as moved.'), findsOneWidget);
    expect(find.text('Do not retry yet.'), findsOneWidget);
    expect(find.text('Check status'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.textContaining('Why you cannot send it again'), findsOneWidget);
    await t.tap(find.text('Check status'));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(find.text('Sent. LKR 13,000.00 to Fathima Nazeer.', skipOffstage: false).evaluate().isNotEmpty || find.textContaining('Confirmed').evaluate().isNotEmpty, isTrue);
  });
}
