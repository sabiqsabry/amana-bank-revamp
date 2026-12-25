import 'package:amana_refresh/design/components/contract_chip.dart';
import 'package:amana_refresh/design/components/money_text.dart';
import 'package:amana_refresh/design/components/share_bar.dart';
import 'package:amana_refresh/design/prefs_scope.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  testWidgets('ShareBar exposes a text equivalent and labels sum to 100', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(host(const ShareBar(customerBps: 6250)));
    await t.pumpAndSettle();
    expect(find.text('You 62.5 %'), findsOneWidget);
    expect(find.text('Amãna 37.5 %'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('You 62.5 percent, Amãna 37.5 percent')), findsOneWidget);
    h.dispose();
  });

  testWidgets('ShareBar clamps and still sums', (t) async {
    await t.pumpWidget(host(const ShareBar(customerBps: 12000)));
    await t.pumpAndSettle();
    expect(find.text('You 100 %'), findsOneWidget);
    expect(find.text('Amãna 0 %'), findsOneWidget);
  });

  testWidgets('MoneyText formats, signs, and hides', (t) async {
    await t.pumpWidget(host(const MoneyText(148693542, size: 20)));
    expect(find.textContaining('1,486,935'), findsOneWidget);
    expect(find.textContaining('LKR'), findsOneWidget);
    await t.pumpWidget(host(const MoneyText(-50000, signed: true)));
    expect(find.textContaining('\u2212'), findsOneWidget);
    await t.pumpWidget(host(const MoneyText(148693542), prefs: const DisplayPrefs(hideBalances: true)));
    expect(find.textContaining('1,486,935'), findsNothing);
  });

  testWidgets('MoneyText settles to the new value', (t) async {
    final key = GlobalKey<State>();
    Widget w(int v) => host(MoneyText(v, key: key, settle: true, size: 20));
    await t.pumpWidget(w(100000));
    await t.pumpWidget(w(200000));
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpAndSettle();
    expect(find.textContaining('2,000'), findsOneWidget);
  });

  testWidgets('MoneyText semantics carry the direction word', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(host(const MoneyText(-150000, signed: true)));
    expect(find.bySemanticsLabel(RegExp('minus 1,500 rupees, debit')), findsOneWidget);
    h.dispose();
  });

  testWidgets('ContractChip shows the contract name and is a 32+ px labelled button', (t) async {
    final h = t.ensureSemantics();
    final repo = (await t.runAsync(loadedRepo))!;
    await t.pumpWidget(host(ContractChip(repo.contract(ContractId.mudaraba))));
    expect(find.text('Mudaraba'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Mudaraba\\.')), findsOneWidget);
    expect(t.getSize(find.byType(ContractChip)).height, greaterThanOrEqualTo(32));
    h.dispose();
  });
}
