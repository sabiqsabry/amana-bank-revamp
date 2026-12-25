/// CustomPaint charts for Plan and Insights. Every chart takes a text alternative (semantics) and the
/// screens that use them also offer the same numbers as a table. Colours come from tokens only.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/money.dart';

String compactMoney(int minor) {
  final v = minor.abs() / 100;
  final sign = minor < 0 ? Money.minus : '';
  if (v >= 1e6) return '$sign${(v / 1e6).toStringAsFixed(v >= 1e7 ? 0 : 1)}M';
  if (v >= 1e3) return '$sign${(v / 1e3).toStringAsFixed(v >= 1e4 ? 0 : 1)}k';
  return '$sign${v.toStringAsFixed(0)}';
}

void _text(Canvas canvas, String s, Offset at, TextStyle style, {TextAlign align = TextAlign.left, double? maxWidth}) {
  final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr, textAlign: align, maxLines: 1, ellipsis: '…')..layout(maxWidth: maxWidth ?? 200);
  final dx = switch (align) { TextAlign.right || TextAlign.end => at.dx - tp.width, TextAlign.center => at.dx - tp.width / 2, _ => at.dx };
  tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
}

/// Progress 0..1 that animates once (700 ms) unless reduce-motion is on.
class _Draw extends StatelessWidget {
  const _Draw({required this.builder});
  final Widget Function(double progress) builder;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Motion.dur(context, Motion.draw), curve: Motion.ease, builder: (_, v, _) => builder(v));
}

// ---------------------------------------------------------------------------------------------- plan vs actual

class PlanActualChart extends StatelessWidget {
  const PlanActualChart({super.key, required this.plan, required this.actual, required this.nowIndex, required this.startLabel, required this.endLabel, required this.semanticLabel, this.height = 220, this.targetMinor});
  /// Cumulative plan per month index. [actual] has the same length; null after the last real month.
  final List<int> plan;
  final List<int?> actual;
  final int nowIndex;
  final String startLabel, endLabel, semanticLabel;
  final double height;
  final int? targetMinor;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Semantics(
      label: semanticLabel, image: true, excludeSemantics: true,
      child: _Draw(builder: (p) => CustomPaint(
        size: Size(double.infinity, height),
        painter: _PlanActualPainter(plan, actual, nowIndex, startLabel, endLabel, targetMinor, c.primary, c.ink, c.muted, c.line, c.surface, t.caption.copyWith(fontSize: 11), p),
      )),
    );
  }
}

class _PlanActualPainter extends CustomPainter {
  _PlanActualPainter(this.plan, this.actual, this.now, this.l0, this.l1, this.target, this.primary, this.ink, this.muted, this.line, this.surface, this.style, this.progress);
  final List<int> plan;
  final List<int?> actual;
  final int now;
  final String l0, l1;
  final int? target;
  final Color primary, ink, muted, line, surface;
  final TextStyle style;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (plan.length < 2) return;
    const left = 44.0, right = 8.0, top = 10.0, bottom = 44.0;
    final w = size.width - left - right, h = size.height - top - bottom;
    final maxV = math.max(target ?? 0, plan.reduce(math.max)).toDouble();
    double x(int i) => left + w * i / (plan.length - 1);
    double y(num v) => top + h * (1 - v / maxV);
    final grid = Paint()..color = line..strokeWidth = 1;
    for (var g = 0; g <= 3; g++) {
      final v = maxV * g / 3;
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), grid);
      _text(canvas, compactMoney(v.round()), Offset(left - 6, y(v)), style.copyWith(color: muted), align: TextAlign.right);
    }
    // plan: dashed muted line
    final planPath = Path();
    for (var i = 0; i < plan.length; i++) {
      i == 0 ? planPath.moveTo(x(i), y(plan[i])) : planPath.lineTo(x(i), y(plan[i]));
    }
    final dashPaint = Paint()..color = muted..style = PaintingStyle.stroke..strokeWidth = 1.6;
    for (final m in planPath.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), dashPaint);
        d += 9;
      }
    }
    // actual: solid primary with soft area, clipped by progress
    final lastReal = actual.lastIndexWhere((e) => e != null);
    if (lastReal >= 1) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, left + w * progress + right, size.height));
      final ap = Path();
      for (var i = 0; i <= lastReal; i++) {
        i == 0 ? ap.moveTo(x(i), y(actual[i]!)) : ap.lineTo(x(i), y(actual[i]!));
      }
      final area = Path.from(ap)..lineTo(x(lastReal), y(0))..lineTo(x(0), y(0))..close();
      canvas.drawPath(area, Paint()..color = primary.withValues(alpha: 0.10));
      canvas.drawPath(ap, Paint()..color = primary..style = PaintingStyle.stroke..strokeWidth = 2.6..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round);
      canvas.drawCircle(Offset(x(lastReal), y(actual[lastReal]!)), 5, Paint()..color = surface);
      canvas.drawCircle(Offset(x(lastReal), y(actual[lastReal]!)), 4, Paint()..color = primary);
      canvas.restore();
    }
    // now marker
    if (now >= 0 && now < plan.length) {
      canvas.drawLine(Offset(x(now), top), Offset(x(now), top + h), Paint()..color = ink.withValues(alpha: 0.5)..strokeWidth = 1);
      _text(canvas, 'now', Offset(x(now), top + h + 30), style.copyWith(color: ink, fontWeight: FontWeight.w600), align: TextAlign.center);
    }
    _text(canvas, l0, Offset(left, top + h + 14), style.copyWith(color: muted));
    _text(canvas, l1, Offset(left + w, top + h + 14), style.copyWith(color: muted), align: TextAlign.right);
  }

  @override
  bool shouldRepaint(_PlanActualPainter o) => o.progress != progress || o.plan != plan || o.actual != actual || o.primary != primary;
}

// ---------------------------------------------------------------------------------------------- ownership over time

/// Stacked area: customer share (brand colour) under Amãna's share (neutral), over instalment months.
/// A simulated path can be drawn on top as a dashed line.
class OwnershipChart extends StatelessWidget {
  const OwnershipChart({super.key, required this.customerBps, required this.nowIndex, required this.startLabel, required this.endLabel, required this.semanticLabel, this.simBps, this.simOffset = 0, this.height = 190});
  /// Customer share in bps at month 0..N.
  final List<int> customerBps;
  final int nowIndex;
  /// Simulated customer share from [simOffset] onwards (index into the same x axis).
  final List<int>? simBps;
  final int simOffset;
  final String startLabel, endLabel, semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Semantics(
      label: semanticLabel, image: true, excludeSemantics: true,
      child: _Draw(builder: (p) => CustomPaint(
        size: Size(double.infinity, height),
        painter: _OwnershipPainter(customerBps, nowIndex, simBps, simOffset, startLabel, endLabel, c.primary, c.surfaceAlt, c.outline, c.ink, c.muted, c.line, t.caption.copyWith(fontSize: 11), p),
      )),
    );
  }
}

class _OwnershipPainter extends CustomPainter {
  _OwnershipPainter(this.s, this.now, this.sim, this.simOffset, this.l0, this.l1, this.primary, this.bank, this.outline, this.ink, this.muted, this.line, this.style, this.progress);
  final List<int> s;
  final int now, simOffset;
  final List<int>? sim;
  final String l0, l1;
  final Color primary, bank, outline, ink, muted, line;
  final TextStyle style;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (s.length < 2) return;
    const left = 34.0, right = 6.0, top = 8.0, bottom = 42.0;
    final w = size.width - left - right, h = size.height - top - bottom;
    double x(int i) => left + w * i / (s.length - 1);
    double y(int bps) => top + h * (1 - bps / 10000);
    // bank (full height) behind
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top, w, h), const Radius.circular(6)), Paint()..color = bank);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(left, 0, w * progress, size.height));
    final a = Path()..moveTo(x(0), y(0));
    for (var i = 0; i < s.length; i++) {
      a.lineTo(x(i), y(s[i]));
    }
    a..lineTo(x(s.length - 1), y(0))..close();
    canvas.drawPath(a, Paint()..color = primary.withValues(alpha: 0.9));
    canvas.restore();
    final g = Paint()..color = line..strokeWidth = 1;
    for (final v in [0, 5000, 10000]) {
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), g);
      _text(canvas, '${v ~/ 100}%', Offset(left - 5, y(v)), style.copyWith(color: muted), align: TextAlign.right);
    }
    if (sim != null && sim!.length > 1) {
      final sp = Path();
      for (var i = 0; i < sim!.length; i++) {
        final xi = simOffset + i;
        if (xi >= s.length) break;
        i == 0 ? sp.moveTo(x(xi), y(sim![i])) : sp.lineTo(x(xi), y(sim![i]));
      }
      final paint = Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 2;
      for (final m in sp.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
          d += 9;
        }
      }
    }
    if (now >= 0 && now < s.length) {
      canvas.drawLine(Offset(x(now), top), Offset(x(now), top + h), Paint()..color = ink..strokeWidth = 1.5);
      canvas.drawCircle(Offset(x(now), y(s[now])), 4.5, Paint()..color = ink);
      _text(canvas, 'now', Offset(x(now), top + h + 29), style.copyWith(color: ink, fontWeight: FontWeight.w600), align: TextAlign.center);
    }
    _text(canvas, l0, Offset(left, top + h + 13), style.copyWith(color: muted));
    _text(canvas, l1, Offset(left + w, top + h + 13), style.copyWith(color: muted), align: TextAlign.right);
  }

  @override
  bool shouldRepaint(_OwnershipPainter o) => o.progress != progress || o.s != s || o.sim != sim || o.now != now;
}

// ---------------------------------------------------------------------------------------------- grouped bars

class BarGroup {
  const BarGroup(this.label, this.a, this.b);
  final String label;
  final int a, b;
}

/// Two bars per group (a = brand colour, b = outlined neutral). Direct value labels on the bars when they fit.
class GroupedBars extends StatelessWidget {
  const GroupedBars({super.key, required this.groups, required this.aLabel, required this.bLabel, required this.semanticLabel, this.height = 190});
  final List<BarGroup> groups;
  final String aLabel, bLabel, semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Semantics(
      label: semanticLabel, image: true, excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, runSpacing: Sp.xs, children: [
          _Key(color: c.primary, label: aLabel),
          const SizedBox(width: Sp.lg),
          _Key(color: c.outline, label: bLabel, outlined: true),
        ]),
        const SizedBox(height: Sp.sm),
        _Draw(builder: (p) => CustomPaint(size: Size(double.infinity, height), painter: _BarsPainter(groups, c.primary, c.surfaceAlt, c.outline, c.muted, c.line, t.caption.copyWith(fontSize: 11), p))),
      ]),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.label, this.outlined = false});
  final Color color;
  final String label;
  final bool outlined;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: outlined ? context.c.surfaceAlt : color, border: outlined ? Border.all(color: color, width: 1.5) : null, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(label, style: context.t.caption),
      ]);
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.g, this.a, this.bFill, this.bLine, this.muted, this.line, this.style, this.progress);
  final List<BarGroup> g;
  final Color a, bFill, bLine, muted, line;
  final TextStyle style;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (g.isEmpty) return;
    const left = 40.0, bottom = 22.0, top = 6.0;
    final w = size.width - left, h = size.height - bottom - top;
    final maxV = math.max(1, g.map((e) => math.max(e.a, e.b)).reduce(math.max)).toDouble();
    double y(num v) => top + h * (1 - v / maxV * progress);
    final gp = Paint()..color = line..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final v = maxV * i / 2;
      final yy = top + h * (1 - v / maxV);
      canvas.drawLine(Offset(left, yy), Offset(size.width, yy), gp);
      _text(canvas, compactMoney(v.round()), Offset(left - 6, yy), style.copyWith(color: muted), align: TextAlign.right);
    }
    final slot = w / g.length;
    final bw = math.min(22.0, slot * 0.34);
    for (var i = 0; i < g.length; i++) {
      final cx = left + slot * i + slot / 2;
      final ra = RRect.fromRectAndCorners(Rect.fromLTRB(cx - bw - 1.5, y(g[i].a), cx - 1.5, top + h), topLeft: const Radius.circular(4), topRight: const Radius.circular(4));
      final rb = RRect.fromRectAndCorners(Rect.fromLTRB(cx + 1.5, y(g[i].b), cx + bw + 1.5, top + h), topLeft: const Radius.circular(4), topRight: const Radius.circular(4));
      canvas.drawRRect(ra, Paint()..color = a);
      canvas.drawRRect(rb, Paint()..color = bFill);
      canvas.drawRRect(rb.deflate(0.75), Paint()..color = bLine..style = PaintingStyle.stroke..strokeWidth = 1.5);
      _text(canvas, g[i].label, Offset(cx, top + h + 12), style.copyWith(color: muted), align: TextAlign.center);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.progress != progress || o.g != g || o.a != a;
}

// ---------------------------------------------------------------------------------------------- single horizontal bar

/// One rounded bar showing [fraction] of its track.
class FractionBar extends StatelessWidget {
  const FractionBar({super.key, required this.fraction, this.height = 10, this.color});
  final double fraction;
  final double height;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: fraction.clamp(0.0, 1.0)), duration: Motion.dur(context, Motion.settle), curve: Motion.ease,
      builder: (_, v, _) => SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _FracPainter(v, color ?? c.primary, c.surfaceAlt, c.line))),
    );
  }
}

class _FracPainter extends CustomPainter {
  _FracPainter(this.f, this.fill, this.track, this.line);
  final double f;
  final Color fill, track, line;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = track);
    if (f > 0) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, math.max(size.height, size.width * f), size.height), r), Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_FracPainter o) => o.f != f || o.fill != fill;
}

/// Mini column chart (e.g. announced past profit rates). Values are bps.
class MiniColumns extends StatelessWidget {
  const MiniColumns({super.key, required this.labels, required this.values, required this.semanticLabel, this.height = 120});
  final List<String> labels;
  final List<int> values;
  final String semanticLabel;
  final double height;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Semantics(
      label: semanticLabel, image: true, excludeSemantics: true,
      child: _Draw(builder: (p) => CustomPaint(size: Size(double.infinity, height), painter: _ColsPainter(labels, values, c.primary, c.muted, c.line, t.caption.copyWith(fontSize: 11), t.captionStrong.copyWith(fontSize: 11, color: c.ink), p))),
    );
  }
}

class _ColsPainter extends CustomPainter {
  _ColsPainter(this.labels, this.v, this.fill, this.muted, this.line, this.style, this.valStyle, this.progress);
  final List<String> labels;
  final List<int> v;
  final Color fill, muted, line;
  final TextStyle style, valStyle;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (v.isEmpty) return;
    const bottom = 18.0, top = 16.0;
    final h = size.height - bottom - top;
    final maxV = v.reduce(math.max).toDouble();
    final minV = 0.0;
    final slot = size.width / v.length;
    final bw = math.min(30.0, slot * 0.55);
    canvas.drawLine(Offset(0, top + h), Offset(size.width, top + h), Paint()..color = line..strokeWidth = 1);
    for (var i = 0; i < v.length; i++) {
      final cx = slot * i + slot / 2;
      final bh = h * ((v[i] - minV) / (maxV - minV)) * progress;
      canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(cx - bw / 2, top + h - bh, bw, bh), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)), Paint()..color = fill);
      _text(canvas, (v[i] / 100).toStringAsFixed(2), Offset(cx, top + h - bh - 8), valStyle, align: TextAlign.center, maxWidth: slot);
      _text(canvas, labels[i], Offset(cx, top + h + 10), style.copyWith(color: muted), align: TextAlign.center, maxWidth: slot);
    }
  }

  @override
  bool shouldRepaint(_ColsPainter o) => o.progress != progress || o.v != v;
}
