/// One haptic per commit, never the only feedback. Paired and rare.
library;

import 'package:flutter/services.dart';

abstract final class Haptics {
  /// Selection snap, toggle, segment change.
  static void tick() => HapticFeedback.selectionClick();
  /// Landing or docking (sheet snaps, pay key).
  static void light() => HapticFeedback.lightImpact();
  /// Confirm and success.
  static void success() => HapticFeedback.mediumImpact();
  /// Error or warning.
  static void error() => HapticFeedback.heavyImpact();
}
