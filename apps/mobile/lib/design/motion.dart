/// Motion tokens (direction.md §7) and reduce-motion aware helpers.
library;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'prefs_scope.dart';

abstract final class Motion {
  static const Duration press = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration settle = Duration(milliseconds: 480);
  static const Duration draw = Duration(milliseconds: 700);
  static const Duration stagger = Duration(milliseconds: 30);
  /// Reduced-motion crossfade.
  static const Duration reduced = Duration(milliseconds: 120);

  /// cubic-bezier(0.22, 1, 0.36, 1)
  static const Curve ease = Cubic(0.22, 1, 0.36, 1);
  /// Exit curve: no ease-in on UI beyond this gentle one.
  static const Curve exit = Cubic(0.4, 0, 1, 1);
  /// Sheet spring: stiffness 380, damping 34 (critically damped, no bounce on money).
  static const SpringDescription spring = SpringDescription(mass: 1, stiffness: 380, damping: 34);

  static SpringSimulation springTo(double from, double to, double velocity) => SpringSimulation(spring, from, to, velocity);

  /// Stagger delay for list index, capped at 8 items.
  static Duration staggerFor(int i) => stagger * (i.clamp(0, 8));

  /// True if the OS or the in-app setting asks for less motion.
  static bool reduce(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) == true || DisplayPrefsScope.of(context).reduceMotion;

  /// Duration, or [Duration.zero] when reducing motion.
  static Duration dur(BuildContext context, Duration d) => reduce(context) ? Duration.zero : d;
  /// Duration, or the short crossfade when reducing motion (use for opacity-only fallbacks).
  static Duration fade(BuildContext context, Duration d) => reduce(context) ? reduced : d;
}
