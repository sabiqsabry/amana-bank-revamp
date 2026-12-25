import 'package:amana_refresh/design/components/tappable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  testWidgets('sign-in: password then OTP reaches the shell; wrong password shows attempts left', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = (await t.runAsync(appState))!;
    await t.pumpWidget(fullApp(s));
    await t.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);
    expect(find.textContaining('demo1234'), findsOneWidget); // visible demo hint
    expect(find.textContaining('Unofficial'), findsWidgets);

    await t.enterText(find.byKey(const ValueKey('username')), 'demo');
    await t.enterText(find.byKey(const ValueKey('password')), 'wrong');
    await t.tap(find.text('Sign in').last);
    await t.pumpAndSettle();
    expect(find.textContaining('2 attempts left'), findsWidgets);

    await t.enterText(find.byKey(const ValueKey('password')), 'demo1234');
    await t.tap(find.text('Sign in').last);
    await t.pumpAndSettle();
    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('otp')), '123456');
    await t.pumpAndSettle();
    expect(s.repo.isAuthenticated, isTrue);
    expect(find.textContaining('Held in trust'), findsWidgets);
    s.dispose();
  });

  testWidgets('shell: five tabs, with every way to pay on the Pay tab', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = (await t.runAsync(appState))!;
    await t.runAsync(() => s.repo.signInWithBiometrics());
    await t.pumpWidget(fullApp(s));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Home, tab 1 of 5')), findsOneWidget);

    await t.tap(find.text('Plan').last);
    await t.pumpAndSettle();
    expect(s.room, 3);
    await t.tap(find.text('Me').last);
    await t.pumpAndSettle();
    expect(s.room, 4);
    await t.tap(find.text('Home').last);
    await t.pumpAndSettle();

    await t.tap(find.text('Pay').last);
    await t.pumpAndSettle();
    expect(s.room, 2);
    for (final l in ['Send', 'Own accounts', 'Pay a bill', 'Scan', 'Scheduled', 'Payees']) {
      expect(find.text(l), findsWidgets, reason: l);
    }
    await t.ensureVisible(find.text('Scheduled').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Scheduled').first);
    await t.pumpAndSettle();
    expect(find.text('Scheduled'), findsWidgets);
    s.dispose();
  });

  testWidgets('nav targets are at least 44 px', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = (await t.runAsync(appState))!;
    await t.runAsync(() => s.repo.signInWithBiometrics());
    await t.pumpWidget(fullApp(s));
    await t.pumpAndSettle();
    for (final label in ['Home', 'Accounts', 'Pay', 'Plan', 'Me']) {
      final size = t.getSize(find.ancestor(of: find.text(label).last, matching: find.byType(Tappable)).first);
      expect(size.height, greaterThanOrEqualTo(44), reason: label);
      expect(size.width, greaterThanOrEqualTo(44), reason: label);
    }
    s.dispose();
  });
}

