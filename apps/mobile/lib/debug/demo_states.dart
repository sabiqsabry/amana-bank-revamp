/// Debug-only screenshot states, chosen with `--dart-define=AMANA_DEMO=<state>`. `main` calls this only when
/// [kDebugMode] is true, so release builds never run it.
///
/// States: `signin`, `home`, `home-dark`, `si130`, `chip`, `pay`, `pay-<step>[|dark|130]` (see `pay_demo.dart`) and
/// `r:<route>[@arg][|dark][|130][|si][|ta][|s600]` (opens a route, optionally scrolled).
library;

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/app_state.dart';
import '../data/mock_banking_repository.dart';
import '../design/components/contract_chip.dart';
import '../domain/l10n.dart';
import '../domain/models.dart';
import '../app/scope.dart';
import 'pay_demo.dart';

const String demoState = String.fromEnvironment('AMANA_DEMO');

Future<void> applyDemoState(AppState state, MockBankingRepository repo) async {
  if (demoState != 'signin') await repo.signInWithBiometrics();
  state.setLang(Lang.en);
  state.setTextScale(TextScaleChoice.normal);
  state.setTheme(demoState == 'home-dark' ? ThemeMode.dark : ThemeMode.light);
  if (demoState == 'si130') {
    state.setLang(Lang.si);
    state.setTextScale(TextScaleChoice.larger);
  }
  if (demoState == 'chip') {
    WidgetsBinding.instance.addPostFrameCallback((_) => Future<void>.delayed(const Duration(seconds: 2), () => showContractSheet(AmanaApp.navigatorKey.currentContext!, repo.contract(ContractId.mudaraba))));
  }
  // Generic screen demo: `r:/cards`, `r:/accounts/detail@acc-sav|dark|130` (opens the route after start-up).
  if (demoState.startsWith('r:')) {
    final parts = demoState.substring(2).split('|');
    final target = parts.first.split('@');
    if (parts.contains('dark')) state.setTheme(ThemeMode.dark);
    if (parts.contains('130')) state.setTextScale(TextScaleChoice.larger);
    if (parts.contains('si')) state.setLang(Lang.si);
    if (parts.contains('ta')) state.setLang(Lang.ta);
    WidgetsBinding.instance.addPostFrameCallback((_) => Future<void>.delayed(const Duration(seconds: 2), () {
          final nav = AmanaApp.navigatorKey.currentState;
          if (target.first == 'room0') return;
          if (target.first == 'room1') { state.goToRoom(1); return; }
          if (target.first == 'room2') { state.goToRoom(2); return; }
          if (target.first == 'room3') { state.goToRoom(3); return; }
          if (target.first == 'room4') { state.goToRoom(4); return; }
          nav?.pushNamed(target.first, arguments: target.length > 1 ? target[1] : null);
          // `|s600` scrolls the first vertical scrollable by 600 px after the route settles (screenshots of lower sections).
          final sc = parts.where((x) => RegExp(r'^s\d+$').hasMatch(x)).firstOrNull;
          if (sc != null) {
            Future<void>.delayed(const Duration(seconds: 2), () {
              void walk(Element e) {
                if (e is StatefulElement && e.state is ScrollableState) {
                  final st = e.state as ScrollableState;
                  if (st.widget.axis == Axis.vertical && st.position.maxScrollExtent > 0) st.position.jumpTo(double.parse(sc.substring(1)).clamp(0, st.position.maxScrollExtent));
                  return;
                }
                e.visitChildren(walk);
              }
              WidgetsBinding.instance.rootElement?.visitChildren(walk);
            });
          }
        }));
  }
  if (demoState.startsWith('pay-')) payDemo(demoState, state, repo);
  if (demoState == 'pay') {
    WidgetsBinding.instance.addPostFrameCallback((_) => Future<void>.delayed(const Duration(seconds: 2), () => AmanaApp.navigatorKey.currentContext!.app.goToRoom(2)));
  }
}
