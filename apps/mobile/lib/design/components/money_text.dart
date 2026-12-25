library;

import 'package:flutter/material.dart';

import '../../domain/money.dart';
import '../motion.dart';
import '../theme.dart';

/// A money figure in serif tabular numerals. Currency code is always shown: `LKR 1,486,935.42`.
/// Hide-balance aware (follows display prefs unless [hidden] is given). With [settle] it plays the
/// Settle on a real data change: 6 px drop and a 480 ms count to the new value (reduced motion:
/// instant swap with a 120 ms fade). The final value is always in the semantics label.
class MoneyText extends StatefulWidget {
  const MoneyText(this.minor, {super.key, this.size = 16, this.color, this.signed = false, this.showCode = true, this.hidden, this.settle = false, this.weight = FontWeight.w500,
      this.direction, this.dimCents = true, this.textAlign});
  final int minor;
  final double size;
  final Color? color;
  final bool signed, showCode, settle, dimCents;
  /// Overrides the display preference when non-null (e.g. tap-to-reveal).
  final bool? hidden;
  final FontWeight weight;
  /// Word for semantics (credit / debit). Derived from the sign when null and [signed] is true.
  final String? direction;
  final TextAlign? textAlign;

  @override
  State<MoneyText> createState() => _MoneyTextState();
}

class _MoneyTextState extends State<MoneyText> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  int _from = 0, _to = 0;

  @override
  void initState() {
    super.initState();
    _from = _to = widget.minor;
  }

  @override
  void didUpdateWidget(MoneyText old) {
    super.didUpdateWidget(old);
    if (widget.settle && old.minor != widget.minor) {
      _from = _shown;
      _to = widget.minor;
      final reduce = Motion.reduce(context);
      _c.duration = reduce ? Motion.reduced : Motion.settle;
      _c.forward(from: 0);
    } else if (!widget.settle) {
      _from = _to = widget.minor;
    }
  }

  int get _shown {
    if (!_c.isAnimating) return widget.minor;
    final v = Motion.ease.transform(_c.value);
    return _from + ((_to - _from) * v).round();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _semantics(bool hidden) {
    if (hidden) return 'Amount hidden';
    final dir = widget.direction ?? (widget.signed ? (widget.minor < 0 ? 'debit' : 'credit') : null);
    return '${Money.spoken(widget.minor)}${dir == null ? '' : ', $dir'}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final hidden = widget.hidden ?? context.hideBalances;
    final color = widget.color ?? context.c.ink;
    final reduce = Motion.reduce(context);
    return Semantics(
      label: _semantics(hidden),
      liveRegion: widget.settle,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final shown = hidden ? 0 : (widget.settle ? _shown : widget.minor);
          final base = t.money(widget.size, color: color, w: widget.weight);
          // Same proportions as the web figure: currency 0.5 em and muted, decimals 0.62 em in the figure colour,
          // a small fixed gap after the code and none between the whole part and the decimals.
          final cur = t.money(widget.size * 0.5, color: widget.dimCents ? context.c.muted : color, w: FontWeight.w500);
          final frac = t.money(widget.size * 0.62, color: color, w: FontWeight.w500);
          final spans = <InlineSpan>[];
          if (hidden) {
            if (widget.showCode) spans.add(TextSpan(text: '${Money.currency}\u2002', style: cur));
            spans.add(TextSpan(text: Money.mask, style: base.copyWith(letterSpacing: widget.size * 0.05)));
          } else {
            final (major, cents) = Money.parts(shown);
            final sign = shown < 0 ? Money.minus : (widget.signed && shown > 0 ? '+' : '');
            if (sign.isNotEmpty) spans.add(TextSpan(text: sign, style: base));
            if (widget.showCode) spans.add(TextSpan(text: '${Money.currency}\u2002', style: cur));
            spans.add(TextSpan(text: major, style: base));
            spans.add(TextSpan(text: '.$cents', style: frac));
          }
          Widget out = Text.rich(TextSpan(children: spans), textAlign: widget.textAlign, maxLines: 1, overflow: TextOverflow.fade, softWrap: false);
          if (widget.settle && _c.isAnimating) {
            final p = Motion.ease.transform(_c.value);
            out = reduce ? Opacity(opacity: p, child: out) : Transform.translate(offset: Offset(0, 6 * (1 - p)), child: out);
          }
          return out;
        },
      ),
    );
  }
}
