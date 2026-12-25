import 'dart:io';

import 'package:amana_refresh/app/app.dart';
import 'package:amana_refresh/app/routes.dart';
import 'package:amana_refresh/design/prefs_scope.dart';
import 'package:amana_refresh/domain/l10n.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:amana_refresh/features/me/notification_settings_screen.dart';
import 'package:amana_refresh/features/me/notifications_screen.dart';
import 'package:amana_refresh/l10n/strings_me.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

QuietWindow window({bool enabled = true, String city = 'Colombo'}) => QuietWindow(enabled: enabled, minutesAround: 15, prayers: const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'], city: city, exceptions: const []);

void main() {
  testWidgets('quiet-window worked example: profit notice held, fraud alert delivered at once', (t) async {
    await t.pumpWidget(host(SingleChildScrollView(child: QuietExample(window: window()))));
    expect(find.byKey(const ValueKey('example-profit')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('example-profit')), matching: find.textContaining('Held until 12:24')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('example-fraud')), matching: find.textContaining('Delivered at once')), findsOneWidget);
    expect(find.textContaining('demo times for late December'), findsOneWidget);
  });

  testWidgets('quiet-window example when switched off: both arrive at once', (t) async {
    await t.pumpWidget(host(SingleChildScrollView(child: QuietExample(window: window(enabled: false)))));
    expect(find.textContaining('Held until'), findsNothing);
    expect(find.textContaining('Delivered at once'), findsNWidgets(2));
    expect(find.textContaining('Quiet window is off'), findsOneWidget);
  });

  testWidgets('the example follows the chosen language', (t) async {
    await t.pumpWidget(host(SingleChildScrollView(child: QuietExample(window: window())), prefs: const DisplayPrefs(lang: Lang.si)));
    expect(find.textContaining(MeStr.exampleHeld.si!), findsOneWidget);
    expect(find.textContaining('Held until'), findsNothing);
  });

  testWidgets('language switch in Settings changes the screen to Sinhala and Tamil', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = (await t.runAsync(appState))!;
    await t.runAsync(() => s.repo.signInWithBiometrics());
    await t.pumpWidget(fullApp(s));
    await t.pumpAndSettle();
    final nav = AmanaApp.navigatorKey.currentState!;
    nav.pushNamed(Routes.settings);
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    await t.tap(find.text('සිංහල'));
    await t.pumpAndSettle();
    expect(find.text('සැකසුම්'), findsWidgets);
    expect(find.text('Settings'), findsNothing);
    await t.tap(find.text('தமிழ்'));
    await t.pumpAndSettle();
    expect(find.text('அமைப்புகள்'), findsWidgets);
    s.dispose();
  });

  testWidgets('notifications: filters, unread count, deep-link action label', (t) async {
    t.view.physicalSize = const Size(390 * 3, 1200 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = (await t.runAsync(appState))!;
    await t.runAsync(() => s.repo.signInWithBiometrics());
    await t.pumpWidget(fullApp(s));
    await t.pumpAndSettle();
    AmanaApp.navigatorKey.currentState!.pushNamed(Routes.notifications);
    await t.pumpAndSettle();
    expect(find.text('Card payment declined'), findsOneWidget);
    expect(find.textContaining('Passed the quiet window'), findsOneWidget);
    await t.tap(find.text('Security'));
    await t.pumpAndSettle();
    expect(find.text('Salary credited'), findsNothing);
    expect(find.text('Card payment declined'), findsOneWidget);
    s.dispose();
  });

  test('every MeStr key has Sinhala and Tamil, in the right script', () {
    final src = File('lib/l10n/strings_me.dart').readAsStringSync();
    final re = RegExp(r"static const (\w+) = L10n\('((?:[^'\\]|\\.)*)'(?:, '((?:[^'\\]|\\.)*)')?(?:, '((?:[^'\\]|\\.)*)')?\);");
    final ms = re.allMatches(src).toList();
    expect(ms.length, greaterThan(200));
    final missing = <String>[], wrong = <String>[];
    for (final m in ms) {
      final si = m.group(3), ta = m.group(4);
      if (si == null || ta == null) {
        missing.add(m.group(1)!);
        continue;
      }
      if (RegExp('[\u0B80-\u0BFF]').hasMatch(si) || RegExp('[\u0D80-\u0DFF]').hasMatch(ta)) wrong.add(m.group(1)!);
    }
    expect(missing, isEmpty, reason: 'Missing si/ta: $missing');
    expect(wrong, isEmpty, reason: 'Wrong script: $wrong');
  });

  test('filterNotifications keeps the right kinds', () async {
    final r = await loadedRepo();
    final all = r.notifications;
    expect(filterNotifications(all, NotifFilter.security).every((n) => n.kind == 'security'), isTrue);
    expect(filterNotifications(all, NotifFilter.unread).every((n) => !n.read), isTrue);
    expect(filterNotifications(all, NotifFilter.all).length, all.length);
  });
}

