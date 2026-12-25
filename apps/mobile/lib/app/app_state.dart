/// App-level state: preferences (persisted), session flow, idle timeout. Bank data lives in the repository.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/banking_repository.dart';
import '../design/prefs_scope.dart';
import '../domain/l10n.dart';
import '../l10n/tr.dart';

enum TextScaleChoice {
  normal(1.0, '100 %'), large(1.15, '115 %'), larger(1.3, '130 %');
  const TextScaleChoice(this.factor, this.label);
  final double factor;
  final String label;
}

class AppState extends ChangeNotifier {
  AppState(this.repo, this.prefs, {this.idleTimeout = const Duration(minutes: 5), this.idleWarning = const Duration(seconds: 30), bool skipSplash = false}) {
    themeMode = ThemeMode.values.asNameMap()[prefs.getString('theme')] ?? ThemeMode.system;
    lang = Lang.parse(prefs.getString('lang'));
    Tr.lang = lang;
    textScale = TextScaleChoice.values.where((e) => e.factor == (prefs.getDouble('textScale') ?? 1.0)).firstOrNull ?? TextScaleChoice.normal;
    reduceMotion = prefs.getBool('reduceMotion') ?? false;
    hideBalances = prefs.getBool('hideBalances') ?? false;
    onboarded = prefs.getBool('onboarded') ?? false;
    splashDone = skipSplash;
    final savedIdle = prefs.getInt('idleMinutes');
    if (savedIdle != null && savedIdle > 0) idleTimeout = Duration(minutes: savedIdle);
  }

  final BankingRepository repo;
  final SharedPreferences prefs;
  /// Session timeout (Me > Security). Persisted; the 30 s warning is fixed.
  Duration idleTimeout;
  final Duration idleWarning;
  /// True after the idle timer (not the user) signed the session out; the sign-in screen explains it once.
  bool sessionExpired = false;

  late ThemeMode themeMode;
  late Lang lang;
  late TextScaleChoice textScale;
  late bool reduceMotion, hideBalances, onboarded, splashDone;

  /// Selected tab in the main shell: 0 Home, 1 Accounts, 2 Pay, 3 Plan, 4 Me.
  int room = 0;

  DisplayPrefs get display => DisplayPrefs(lang: lang, reduceMotion: reduceMotion, hideBalances: hideBalances);

  void _save() => notifyListeners();

  void setTheme(ThemeMode m) { themeMode = m; prefs.setString('theme', m.name); _save(); }
  void setLang(Lang l) { lang = l; Tr.lang = l; prefs.setString('lang', l.name); _save(); }
  void setTextScale(TextScaleChoice s) { textScale = s; prefs.setDouble('textScale', s.factor); _save(); }
  void setReduceMotion(bool v) { reduceMotion = v; prefs.setBool('reduceMotion', v); _save(); }
  void setHideBalances(bool v) { hideBalances = v; prefs.setBool('hideBalances', v); _save(); }
  void toggleHideBalances() => setHideBalances(!hideBalances);
  void finishSplash() { if (!splashDone) { splashDone = true; _save(); } }
  void finishOnboarding() { onboarded = true; prefs.setBool('onboarded', true); _save(); }
  void setIdleTimeout(Duration d) { idleTimeout = d; prefs.setInt('idleMinutes', d.inMinutes); if (repo.isAuthenticated && !warning) _arm(); _save(); }
  void clearSessionExpired() { if (sessionExpired) { sessionExpired = false; notifyListeners(); } }
  void goToRoom(int i) { if (room != i) { room = i; _save(); } }

  // ---- idle session
  Timer? _warnTimer, _outTimer;
  bool warning = false;
  DateTime? warnAt;
  void touch() {
    if (!repo.isAuthenticated) return;
    if (warning) return; // only the sheet's "Stay signed in" resets once warned
    _arm();
  }

  void _arm() {
    _warnTimer?.cancel();
    _outTimer?.cancel();
    _warnTimer = Timer(idleTimeout - idleWarning, () {
      warning = true;
      warnAt = DateTime.now().add(idleWarning);
      notifyListeners();
      _outTimer = Timer(idleWarning, () { sessionExpired = true; signOut(); });
    });
  }

  void startSession() { warning = false; sessionExpired = false; _arm(); }
  void staySignedIn() { warning = false; _outTimer?.cancel(); _arm(); notifyListeners(); }

  void signOut() {
    _warnTimer?.cancel();
    _outTimer?.cancel();
    warning = false;
    room = 0;
    repo.signOut();
    notifyListeners();
  }

  @override
  void dispose() {
    _warnTimer?.cancel();
    _outTimer?.cancel();
    super.dispose();
  }
}
