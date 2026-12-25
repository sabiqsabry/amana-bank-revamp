/// Display preferences visible to design widgets without depending on app state.
library;

import 'package:flutter/widgets.dart';

import '../domain/l10n.dart';

@immutable
class DisplayPrefs {
  const DisplayPrefs({this.lang = Lang.en, this.reduceMotion = false, this.hideBalances = false});
  final Lang lang;
  final bool reduceMotion, hideBalances;
  @override
  bool operator ==(Object other) => other is DisplayPrefs && other.lang == lang && other.reduceMotion == reduceMotion && other.hideBalances == hideBalances;
  @override
  int get hashCode => Object.hash(lang, reduceMotion, hideBalances);
}

class DisplayPrefsScope extends InheritedWidget {
  const DisplayPrefsScope({super.key, required this.prefs, required super.child});
  final DisplayPrefs prefs;

  static DisplayPrefs of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DisplayPrefsScope>()?.prefs ?? const DisplayPrefs();

  @override
  bool updateShouldNotify(DisplayPrefsScope old) => old.prefs != prefs;
}
