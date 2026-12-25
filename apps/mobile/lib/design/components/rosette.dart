/// The Rosette grid. direction.md §6: ONLY five places, hairline, 6 to 10 % opacity, never behind
/// text lists, never looped. The [RosettePlace] argument is required so every use is declared.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../motion.dart';
import '../rosette_paths.dart';
import '../theme.dart';

enum RosettePlace {
  /// (1) card art
  cardArt,
  /// (2) sign-in and splash backdrop
  authBackdrop,
  /// (3) empty states
  emptyState,
  /// (4) printed receipts and statements
  receipt,
  /// (5) the track behind Share Bars on financing screens
  shareTrack,
  /// (6) the plum field at the top of Home
  homeField,
}

Path _parse(String d) {
  final p = Path();
  final tok = RegExp(r'[MLZ]|-?\d+(?:\.\d+)?').allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  while (i < tok.length) {
    final cmd = tok[i++];
    switch (cmd) {
      case 'M':
        p.moveTo(double.parse(tok[i]), double.parse(tok[i + 1]));
        i += 2;
      case 'L':
        p.lineTo(double.parse(tok[i]), double.parse(tok[i + 1]));
        i += 2;
      case 'Z':
        p.close();
    }
  }
  return p;
}

final List<Path> _tilePaths = rosetteTilePaths.map(_parse).toList(growable: false);
final List<Path> _largePaths = rosetteLargePaths.map(_parse).toList(growable: false);

class _TilePainter extends CustomPainter {
  _TilePainter(this.color, this.tile, this.progress, this.offset);
  final Color color;
  final double tile, progress;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke..color = color..strokeWidth = 0.75..strokeJoin = StrokeJoin.miter;
    canvas.clipRect(Offset.zero & size);
    final k = tile / 96;
    final cols = (size.width / tile).ceil() + 2, rows = (size.height / tile).ceil() + 2;
    for (var r = -1; r < rows; r++) {
      for (var c = -1; c < cols; c++) {
        canvas.save();
        canvas.translate(c * tile + offset.dx % tile, r * tile + offset.dy % tile);
        canvas.scale(k);
        for (final p in _tilePaths) {
          if (progress >= 1) {
            canvas.drawPath(p, paint);
          } else {
            for (final m in p.computeMetrics()) {
              canvas.drawPath(m.extractPath(0, m.length * progress), paint);
            }
          }
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_TilePainter o) => o.color != color || o.tile != tile || o.progress != progress || o.offset != offset;
}

/// A tiled hairline rosette fill. Wrap or Stack behind non-text content only.
class RosettePattern extends StatelessWidget {
  const RosettePattern({super.key, required this.place, this.opacity = 0.08, this.tile = 96, this.color, this.progress = 1, this.offset = Offset.zero});
  final RosettePlace place;
  final double opacity, tile, progress;
  final Color? color;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    assert(opacity >= 0.06 && opacity <= 0.10, 'Rosette opacity must stay between 6 % and 10 %.');
    final col = (color ?? context.c.primary).withValues(alpha: opacity);
    return ExcludeSemantics(child: RepaintBoundary(child: CustomPaint(painter: _TilePainter(col, tile, progress, offset), size: Size.infinite)));
  }
}

/// A rosette pattern behind [child] (sign-in, splash, empty states, receipts).
class RosetteBackdrop extends StatelessWidget {
  const RosetteBackdrop({super.key, required this.place, required this.child, this.opacity = 0.08, this.tile = 96, this.fadeBottom = false, this.color});
  final Color? color;
  final RosettePlace place;
  final Widget child;
  final double opacity, tile;
  /// Fades the pattern out towards the bottom so content stays calm.
  final bool fadeBottom;

  @override
  Widget build(BuildContext context) {
    Widget pat = RosettePattern(place: place, opacity: opacity, tile: tile, color: color);
    if (fadeBottom) {
      pat = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Colors.transparent], stops: [0.2, 1]).createShader(r),
        child: pat,
      );
    }
    return Stack(children: [Positioned.fill(child: pat), child]);
  }
}

class _LargePainter extends CustomPainter {
  _LargePainter(this.color, this.progress, this.width);
  final Color color;
  final double progress, width;
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 512;
    canvas.scale(k);
    final paint = Paint()..style = PaintingStyle.stroke..color = color..strokeWidth = width / k..strokeJoin = StrokeJoin.miter;
    for (final p in _largePaths) {
      if (progress >= 1) {
        canvas.drawPath(p, paint);
      } else {
        for (final ui.PathMetric m in p.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length * progress), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LargePainter o) => o.progress != progress || o.color != color;
}

/// The single large rosette drawn once (stroke reveal, 700 ms). Reduced motion: shows at once with a fade.
class RosetteDraw extends StatefulWidget {
  const RosetteDraw({super.key, required this.place, this.size = 200, this.color, this.opacity = 1, this.strokeWidth = 1.2, this.autoStart = true, this.onDone});
  final RosettePlace place;
  final double size, opacity, strokeWidth;
  final Color? color;
  final bool autoStart;
  final VoidCallback? onDone;
  @override
  State<RosetteDraw> createState() => RosetteDrawState();
}

class RosetteDrawState extends State<RosetteDraw> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.draw);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && widget.autoStart) {
      _started = true;
      if (Motion.reduce(context)) {
        _c.duration = Motion.reduced;
      }
      _c.forward().whenComplete(() => widget.onDone?.call());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = (widget.color ?? context.c.primary).withValues(alpha: widget.opacity);
    final reduce = Motion.reduce(context);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final p = reduce ? 1.0 : Motion.ease.transform(_c.value);
          return Opacity(opacity: reduce ? _c.value : 1, child: CustomPaint(size: Size.square(widget.size), painter: _LargePainter(col, p, widget.strokeWidth)));
        },
      ),
    );
  }
}
