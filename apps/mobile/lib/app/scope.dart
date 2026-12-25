library;

import 'package:flutter/widgets.dart';

import '../data/banking_repository.dart';
import 'app_state.dart';

/// Gives widgets the [AppState] and the repository; rebuilds dependants when either changes.
class AppScope extends InheritedNotifier<Listenable> {
  AppScope({super.key, required this.state, required super.child}) : super(notifier: Listenable.merge([state, state.repo]));
  final AppState state;

  static AppScope _of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>() ?? (throw StateError('No AppScope above this widget.'));
  static AppState stateOf(BuildContext c) => _of(c).state;
  static BankingRepository repoOf(BuildContext c) => _of(c).state.repo;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.stateOf(this);
  BankingRepository get repo => AppScope.repoOf(this);
}
