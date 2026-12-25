/// The signature graphic: a segmented bar. Customer share in brand purple, Amãna's share neutral.
/// Used wherever money is shared or ownership moves. Animates once per value change (480 ms,
/// reduced motion: instant). Always has a text equivalent.
library;

import 'package:flutter/material.dart';

import '../../domain/shares.dart';
import '../motion.dart';
import '../theme.dart';
import '../tokens.dart';
import 'rosette.dart';

class ShareBar extends StatelessWidget {
  const ShareBar({
    super.key, required this.customerBps, this.height = 14, this.customerLabel = 'You', this.bankLabel = 'Amãna', this.showLabels = true, this.financingTrack = false, this.animate = true,
    this.semanticLabel, this.customerColor, this.compact = false,
  });
  /// The customer's share in basis points (0 to 10000). Bank share is the remainder, so they always sum to 10000.
  final int customerBps;
  final double height;
  final String customerLabel, bankLabel;
  final bool showLabels, animate, compact;
  /// Draws the rosette track behind the bar (the 5th allowed rosette place; financing screens only).
  final bool financingTrack;
  final String? semanticLabel;
  final Color? customerColor;

  @override
  Widget build(BuildContext context) {
    final split = ShareSplit.fromBps(customerBps);
    final c = context.c;
    final t = context.t;
    final dur = animate ? Motion.dur(context, Motion.settle) : Duration.zero;
    final label = semanticLabel ?? '$customerLabel ${split.customerLabel.replaceAll(' %', ' percent')}, $bankLabel ${split.bankLabel.replaceAll(' %', ' percent')}';
    return Semantics(
      label: label,
      container: true,
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: split.customerFraction),
          duration: dur,
          curve: Motion.ease,
          builder: (context, v, _) => SizedBox(
            height: height,
            child: Stack(fit: StackFit.expand, children: [
              if (financingTrack) ClipRRect(borderRadius: BorderRadius.circular(height / 2), child: RosetteBackdrop(place: RosettePlace.shareTrack, opacity: 0.10, tile: 28, child: const SizedBox.expand())),
              CustomPaint(painter: _BarPainter(fraction: v, customer: customerColor ?? c.primary, bank: c.surfaceAlt, outline: c.line, financing: financingTrack)),
            ]),
          ),
        ),
        if (showLabels) ...[
          SizedBox(height: compact ? Sp.xs : Sp.sm),
          // A Wrap so the two keys drop onto separate lines at large text sizes instead of overflowing.
          Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: Sp.md, runSpacing: 2, children: [
            _Key(color: customerColor ?? c.primary, text: '$customerLabel ${split.customerLabel}', style: t.label),
            _Key(color: c.outline, text: '$bankLabel ${split.bankLabel}', style: t.label, end: true),
          ]),
        ],
      ]),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.text, required this.style, this.end = false});
  final Color color;
  final String text;
  final TextStyle style;
  final bool end;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        if (!end) _dot(),
        Flexible(child: Text(text, style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
        if (end) _dot(),
      ]);
  Widget _dot() => Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))));
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.fraction, required this.customer, required this.bank, required this.outline, required this.financing});
  final double fraction;
  final Color customer, bank, outline;
  final bool financing;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    final full = RRect.fromRectAndRadius(Offset.zero & size, r);
    if (!financing) canvas.drawRRect(full, Paint()..color = bank);
    const gap = 2.0;
    final w = size.width * fraction;
    if (fraction > 0) {
      final cw = w.clamp(size.height / 2, size.width);
      canvas.save();
      canvas.clipRRect(full);
      canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(0, 0, cw, size.height), topLeft: r, bottomLeft: r, topRight: fraction >= 1 ? r : const Radius.circular(3), bottomRight: fraction >= 1 ? r : const Radius.circular(3)), Paint()..color = customer);
      canvas.restore();
      if (fraction < 1 && financing) {
        canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(cw + gap, 0, size.width - cw - gap, size.height), topRight: r, bottomRight: r, topLeft: const Radius.circular(3), bottomLeft: const Radius.circular(3)), Paint()..color = bank.withValues(alpha: 0.85));
      }
    }
    canvas.drawRRect(full.deflate(0.5), Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = outline);
  }

  @override
  bool shouldRepaint(_BarPainter o) => o.fraction != fraction || o.customer != customer || o.bank != bank;
}

/// A thin plan-versus-actual line for pots: track, actual fill, and a tick at where the plan says you
/// should be. Text equivalent supplied by the caller.
class PlanLine extends StatelessWidget {
  const PlanLine({super.key, required this.actual, this.plan, this.height = 4, required this.semanticLabel});
  /// 0..1 of target. [plan] null draws no tick.
  final double actual;
  final double? plan;
  final double height;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      label: semanticLabel, excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: actual.clamp(0.0, 1.0)),
        duration: Motion.dur(context, Motion.settle),
        curve: Motion.ease,
        builder: (context, v, _) => SizedBox(height: height + 6, child: CustomPaint(painter: _LinePainter(v, plan?.clamp(0.0, 1.0), c.primary, c.line, c.ink, height))),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.actual, this.plan, this.fill, this.track, this.tick, this.h);
  final double actual, h;
  final double? plan;
  final Color fill, track, tick;
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final r = Radius.circular(h / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, size.width, h), r), Paint()..color = track);
    if (actual > 0) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, size.width * actual, h), r), Paint()..color = fill);
    if (plan != null) canvas.drawRect(Rect.fromLTWH(size.width * plan! - 1, 0, 2, size.height), Paint()..color = tick);
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.actual != actual || o.plan != plan || o.fill != fill;
}
