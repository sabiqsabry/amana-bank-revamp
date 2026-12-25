/// Base for everything pressable: press-scale (0.98 in 100 ms), keyboard focus ring, 44+ px hit area,
/// semantics. No Material ripple. Haptics are opt-in and paired.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../haptics.dart';
import '../motion.dart';
import '../theme.dart';
import '../tokens.dart';

class Tappable extends StatefulWidget {
  const Tappable({
    super.key, required this.child, this.onTap, this.onLongPress, this.semanticLabel, this.semanticHint, this.minSize = kTap, this.scale = 0.98, this.haptic = false,
    this.radius = Rad.md, this.isButton = true, this.excludeSemantics = false, this.selected,
  });
  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final String? semanticLabel, semanticHint;
  final double minSize, scale, radius;
  final bool haptic, isButton, excludeSemantics;
  final bool? selected;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _down = false, _focused = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  void _activate() {
    if (widget.haptic) Haptics.light();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final reduce = context.reduceMotion;
    Widget body = ConstrainedBox(
      constraints: BoxConstraints(minWidth: widget.minSize, minHeight: widget.minSize),
      child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, heightFactor: 1, child: widget.child),
    );
    body = AnimatedScale(scale: _down && !reduce ? widget.scale : 1, duration: Motion.press, curve: Motion.ease, child: body);
    body = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(widget.radius), border: Border.all(color: _focused ? c.primary : Colors.transparent, width: 2)),
      child: body,
    );
    final detector = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { _activate(); return null; })},
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => _set(true) : null,
        onTapUp: _enabled ? (_) => _set(false) : null,
        onTapCancel: _enabled ? () => _set(false) : null,
        onTap: widget.onTap == null ? null : _activate,
        onLongPress: widget.onLongPress,
        excludeFromSemantics: true,
        child: body,
      ),
    );
    return Semantics(
      container: true, button: widget.isButton, enabled: _enabled, selected: widget.selected, label: widget.semanticLabel, hint: widget.semanticHint,
      excludeSemantics: widget.excludeSemantics, onTap: widget.onTap == null ? null : _activate, onLongPress: widget.onLongPress,
      child: detector,
    );
  }
}

/// Convenience wrapper: press feedback only (no semantics of its own).
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, required this.onTap, this.scale = 0.98});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
      onTapCancel: widget.onTap == null ? null : () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(scale: _down && !context.reduceMotion ? widget.scale : 1, duration: Motion.press, curve: Motion.ease, child: widget.child),
    );
  }
}
