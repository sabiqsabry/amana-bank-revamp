library;

import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';
import 'tappable.dart';

enum ButtonVariant { primary, secondary, quiet, destructive }

/// Four variants, loading without width change (label keeps its space, spinner overlays), disabled state.
class AmanaButton extends StatelessWidget {
  const AmanaButton({super.key, required this.label, required this.onPressed, this.variant = ButtonVariant.primary, this.icon, this.loading = false, this.expand = true, this.compact = false, this.semanticLabel});
  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final IconData? icon;
  final bool loading, expand, compact;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final enabled = onPressed != null && !loading;
    final (bg, fg, border) = switch (variant) {
      ButtonVariant.primary => (c.primary, c.onPrimary, c.primary),
      ButtonVariant.secondary => (c.surface, c.primary, c.line),
      ButtonVariant.quiet => (Colors.transparent, c.primary, Colors.transparent),
      ButtonVariant.destructive => (c.errorSoft, c.error, c.error),
    };
    final h = compact ? 44.0 : 52.0;
    final content = Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: Sp.sm)],
      Flexible(child: Text(label, style: t.button.copyWith(color: fg), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis)),
    ]);
    final face = Container(
      constraints: BoxConstraints(minHeight: h),
      padding: EdgeInsets.symmetric(horizontal: compact ? Sp.lg : Sp.xl, vertical: Sp.sm),
      decoration: BoxDecoration(color: bg, borderRadius: Rad.rPill, border: Border.all(color: border, width: 1.5)),
      alignment: Alignment.center,
      child: Stack(alignment: Alignment.center, children: [
        Opacity(opacity: loading ? 0 : 1, child: content),
        if (loading) SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, valueColor: AlwaysStoppedAnimation(fg))),
      ]),
    );
    return Opacity(
      opacity: onPressed == null && !loading ? 0.45 : 1,
      child: Tappable(
        onTap: enabled ? onPressed : null,
        minSize: h,
        radius: Rad.pill,
        haptic: variant == ButtonVariant.primary,
        semanticLabel: loading ? '${semanticLabel ?? label}, working' : (semanticLabel ?? label),
        excludeSemantics: true,
        child: expand ? SizedBox(width: double.infinity, child: face) : face,
      ),
    );
  }
}
