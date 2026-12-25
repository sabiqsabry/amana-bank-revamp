import 'dart:io';

import 'package:amana_refresh/app/app.dart';
import 'package:amana_refresh/app/app_state.dart';
import 'package:amana_refresh/data/mock_banking_repository.dart';
import 'package:amana_refresh/design/prefs_scope.dart';
import 'package:amana_refresh/design/theme.dart';
import 'package:amana_refresh/design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wraps a widget in the themed app chrome used by component tests.
Widget host(Widget child, {bool dark = false, DisplayPrefs prefs = const DisplayPrefs(), double width = 390}) => DisplayPrefsScope(
      prefs: prefs,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AmanaTheme.build(dark ? AmanaColors.dark : AmanaColors.light, prefs.lang),
        home: Scaffold(body: Center(child: SizedBox(width: width, child: child))),
      ),
    );

Future<MockBankingRepository> loadedRepo() async {
  final r = MockBankingRepository(latency: Duration.zero, jsonLoader: () async => File('assets/shared/mock-data.json').readAsString());
  await r.load();
  return r;
}

Future<AppState> appState({bool onboarded = true, bool splash = true}) async {
  SharedPreferences.setMockInitialValues({'onboarded': onboarded});
  final prefs = await SharedPreferences.getInstance();
  return AppState(await loadedRepo(), prefs, skipSplash: splash);
}

Widget fullApp(AppState s) => AmanaApp(state: s);
