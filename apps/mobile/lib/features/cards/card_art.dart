/// Visa debit card art. The Rosette is permitted here (place 1). Tilts subtly toward the finger while it is down
/// (Listener, so vertical scrolling is never blocked); reduced motion: no tilt, no parallax.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/rosette.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/type.dart';
import '../../domain/models.dart';
import '../../l10n/tr.dart';

enum CardArtState { active, frozen, blocked }

class CardArt extends StatefulWidget {
  const CardArt({super.key, required this.card, this.state = CardArtState.active, this.revealedNumber, this.revealedCvv, this.stateLabel});
  final BankCard card;
  final CardArtState state;
  /// Full demo number while details are revealed; null shows the masked number.
  final String? revealedNumber, revealedCvv;
  final String? stateLabel;

  @override
  State<CardArt> createState() => _CardArtState();
}

class _CardArtState extends State<CardArt> with SingleTickerProviderStateMixin {
  late final AnimationController _back;
  Offset _tilt = Offset.zero, _from = Offset.zero; // x,y in -1..1

  @override
  void initState() {
    super.initState();
    _back = AnimationController(vsync: this, duration: Motion.slow)..addListener(() => setState(() => _tilt = Offset.lerp(_from, Offset.zero, Motion.ease.transform(_back.value))!));
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _move(PointerEvent e, Size size) {
    if (Motion.reduce(context)) return;
    _back.stop();
    final dx = ((e.localPosition.dx / size.width) * 2 - 1).clamp(-1.0, 1.0);
    final dy = ((e.localPosition.dy / size.height) * 2 - 1).clamp(-1.0, 1.0);
    setState(() => _tilt = Offset(dx, dy));
  }

  void _release() {
    _from = _tilt;
    if (_tilt != Offset.zero) _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final card = widget.card;
    final number = widget.revealedNumber ?? '\u2022\u2022\u2022\u2022  \u2022\u2022\u2022\u2022  \u2022\u2022\u2022\u2022  ${card.last4}';
    final label = tl('Amãna Visa debit card ending {0}, {1}, expires {2}.{3}', [card.last4, card.holderName, card.expiry, widget.state == CardArtState.active ? '' : ' ${widget.stateLabel ?? widget.state.name}.']);
    return Semantics(
      label: label, image: true, excludeSemantics: true,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AspectRatio(
            aspectRatio: 1.586,
            child: LayoutBuilder(builder: (context, cons) {
              final size = cons.biggest;
              final u = size.width / 360; // design unit
              return Listener(
                onPointerDown: (e) => _move(e, size),
                onPointerMove: (e) => _move(e, size),
                onPointerUp: (_) => _release(),
                onPointerCancel: (_) => _release(),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..setEntry(3, 2, 0.0012)..rotateX(-_tilt.dy * 0.10)..rotateY(_tilt.dx * 0.12),
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
                    child: Container(
                      decoration: BoxDecoration(
                        color: c.card, borderRadius: BorderRadius.circular(18 * u),
                        border: Border.all(color: c.onCard.withValues(alpha: 0.14)),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? 0.5 : 0.22), blurRadius: 24 * u, offset: Offset(_tilt.dx * -6, 12 * u - _tilt.dy * 4))],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18 * u),
                        child: Stack(fit: StackFit.expand, children: [
                          Positioned.fill(child: RosettePattern(place: RosettePlace.cardArt, opacity: 0.10, tile: 44, color: c.onCard, offset: Offset(_tilt.dx * -10, _tilt.dy * -8))),
                          Padding(
                            padding: EdgeInsets.all(20 * u),
                            child: DefaultTextStyle(
                              style: TextStyle(color: c.onCard, fontFamily: Fonts.ui),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Text('Am\u00e3na', style: TextStyle(fontFamily: Fonts.display, fontWeight: FontWeight.w600, fontSize: 24 * u, color: c.onCard)),
                                  const Spacer(),
                                  Text('DEBIT', style: TextStyle(fontSize: 11 * u, letterSpacing: 1.6, fontWeight: FontWeight.w600, color: c.onCard.withValues(alpha: 0.8))),
                                ]),
                                SizedBox(height: 14 * u),
                                Container(width: 44 * u, height: 32 * u, decoration: BoxDecoration(color: c.signal, borderRadius: BorderRadius.circular(6 * u)), child: CustomPaint(painter: _ChipLines(c.card.withValues(alpha: 0.45)))),
                                const Spacer(),
                                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(number, style: TextStyle(fontFamily: Fonts.mono, fontSize: 19 * u, letterSpacing: 1.2, color: c.onCard, fontWeight: FontWeight.w500))),
                                SizedBox(height: 10 * u),
                                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(card.holderName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13 * u, letterSpacing: 0.8, fontWeight: FontWeight.w500)),
                                    Text(widget.revealedCvv == null ? 'VALID THRU ${card.expiry}' : 'EXP ${card.expiry}   CVV ${widget.revealedCvv}', style: TextStyle(fontSize: 11 * u, letterSpacing: 0.6, color: c.onCard.withValues(alpha: 0.8))),
                                  ])),
                                  Text('VISA', style: TextStyle(fontSize: 26 * u, fontStyle: FontStyle.italic, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: c.onCard)),
                                ]),
                              ]),
                            ),
                          ),
                          if (widget.state != CardArtState.active) Positioned.fill(child: _StateVeil(state: widget.state, label: widget.stateLabel, u: u, veil: c.card, pill: c.onCard, ink: c.card)),
                        ]),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _StateVeil extends StatelessWidget {
  const _StateVeil({required this.state, required this.label, required this.u, required this.veil, required this.pill, required this.ink});
  final Color veil, pill, ink;
  final CardArtState state;
  final String? label;
  final double u;
  @override
  Widget build(BuildContext context) {
    final blocked = state == CardArtState.blocked;
    return Container(
      color: veil.withValues(alpha: blocked ? 0.78 : 0.62),
      alignment: Alignment.center,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * u, vertical: 8 * u),
        decoration: BoxDecoration(color: pill, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(blocked ? LucideIcons.ban : LucideIcons.snowflake, size: 18 * u, color: ink),
          SizedBox(width: 8 * u),
          Text(label ?? (blocked ? tl('Blocked') : tl('Frozen')), style: TextStyle(fontFamily: Fonts.ui, fontWeight: FontWeight.w600, fontSize: 15 * u, color: ink)),
        ]),
      ),
    );
  }
}

class _ChipLines extends CustomPainter {
  _ChipLines(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1;
    canvas.drawLine(Offset(0, s.height / 2), Offset(s.width, s.height / 2), p);
    canvas.drawLine(Offset(s.width / 3, 0), Offset(s.width / 3, s.height), p);
    canvas.drawLine(Offset(s.width * 2 / 3, 0), Offset(s.width * 2 / 3, s.height), p);
  }
  @override
  bool shouldRepaint(_ChipLines o) => o.color != color;
}
