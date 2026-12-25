/// Pure rules for the Me room: password, limits, abstract map projection. No UI, no I/O.
library;

import 'dart:math' as math;

import 'models.dart';

// ------------------------------------------------------------------ password

enum PasswordProblem { currentMissing, tooShort, tooLong, sameAsCurrent, hasUsername, mismatch }

/// Length over composition; paste allowed; no expiry; no forced symbols.
List<PasswordProblem> checkNewPassword({required String current, required String next, required String confirm, String username = 'demo'}) {
  final out = <PasswordProblem>[];
  if (current.isEmpty) out.add(PasswordProblem.currentMissing);
  if (next.length < 12) out.add(PasswordProblem.tooShort);
  if (next.length > 128) out.add(PasswordProblem.tooLong);
  if (next.isNotEmpty && current.isNotEmpty && next == current) out.add(PasswordProblem.sameAsCurrent);
  if (next.isNotEmpty && username.isNotEmpty && next.toLowerCase().contains(username.toLowerCase())) out.add(PasswordProblem.hasUsername);
  if (next.isNotEmpty && confirm != next) out.add(PasswordProblem.mismatch);
  return out;
}

// ------------------------------------------------------------------ limits

enum LimitProblem { empty, negative, overBankMax, notAbove }

class LimitCheck {
  const LimitCheck.ok({this.alreadyUsedMinor}) : problem = null;
  const LimitCheck.bad(this.problem) : alreadyUsedMinor = null;
  final LimitProblem? problem;
  /// Set when the new limit is below what was already used today (a warning, still valid).
  final int? alreadyUsedMinor;
  bool get ok => problem == null;
}

LimitCheck checkUserLimit(int? newMinor, LimitSet set) {
  if (newMinor == null) return const LimitCheck.bad(LimitProblem.empty);
  if (newMinor < 0) return const LimitCheck.bad(LimitProblem.negative);
  if (newMinor > set.dailyMaxMinor) return const LimitCheck.bad(LimitProblem.overBankMax);
  if (newMinor < set.usedTodayMinor) return LimitCheck.ok(alreadyUsedMinor: set.usedTodayMinor);
  return const LimitCheck.ok();
}

/// A temporary increase must go above the current limit and stay within the bank maximum.
LimitCheck checkTemporaryIncrease(int? newMinor, LimitSet set) {
  final base = checkUserLimit(newMinor, set);
  if (!base.ok) return base;
  if (newMinor! <= set.dailyUserMinor) return const LimitCheck.bad(LimitProblem.notAbove);
  return const LimitCheck.ok();
}

// ------------------------------------------------------------------ abstract map

class MapPt {
  const MapPt(this.x, this.y);
  final double x, y;
}

/// Projects lat/lng into a 0..100 box with uniform scale, centred, padded. No tiles, no network.
List<MapPt> projectPoints(List<(double lat, double lng)> pts, {double pad = 0.14}) {
  if (pts.isEmpty) return const [];
  final lats = pts.map((p) => p.$1), lngs = pts.map((p) => p.$2);
  final minLat = lats.reduce(math.min), maxLat = lats.reduce(math.max), minLng = lngs.reduce(math.min), maxLng = lngs.reduce(math.max);
  final span = math.max(math.max(maxLat - minLat, maxLng - minLng), 1e-6);
  final cLat = (minLat + maxLat) / 2, cLng = (minLng + maxLng) / 2;
  final k = (1 - 2 * pad) * 100 / span;
  return [for (final p in pts) MapPt(50 + (p.$2 - cLng) * k, 50 - (p.$1 - cLat) * k)];
}

/// Schematic de-clutter: pins closer than [minDist] are pushed apart so each stays tappable.
List<MapPt> spreadPoints(List<MapPt> pts, {double minDist = 15, double lo = 8, double hi = 92}) {
  final x = [for (final p in pts) p.x], y = [for (final p in pts) p.y];
  for (var it = 0; it < 80; it++) {
    var moved = false;
    for (var i = 0; i < x.length; i++) {
      for (var j = i + 1; j < x.length; j++) {
        var dx = x[j] - x[i], dy = y[j] - y[i];
        var d = math.sqrt(dx * dx + dy * dy);
        if (d >= minDist) continue;
        if (d < 1e-6) { dx = 1; dy = 0; d = 1; }
        final push = (minDist - d) / 2 + 0.01;
        final ux = dx / d, uy = dy / d;
        x[i] -= ux * push; y[i] -= uy * push; x[j] += ux * push; y[j] += uy * push;
        moved = true;
      }
    }
    for (var i = 0; i < x.length; i++) {
      x[i] = x[i].clamp(lo, hi);
      y[i] = y[i].clamp(lo, hi);
    }
    if (!moved) break;
  }
  return [for (var i = 0; i < x.length; i++) MapPt(x[i], y[i])];
}
