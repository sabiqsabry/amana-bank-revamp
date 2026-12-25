library;

import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';
import 'tappable.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.padding = const EdgeInsets.fromLTRB(0, Sp.xxl, 0, Sp.md), this.trailing});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: padding,
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(child: Semantics(header: true, child: Text(title, style: t.h3))),
        if (trailing != null) Flexible(child: trailing!),
        // Flexible, so long Tamil or Sinhala actions wrap instead of pushing the title off the screen.
        if (action != null)
          ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.45), child: Tappable(onTap: onAction, semanticLabel: '$action, $title', excludeSemantics: true, radius: Rad.sm, child: Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.sm), child: Text(action!, style: t.label.copyWith(color: context.c.primary), textAlign: TextAlign.end)))),
      ]),
    );
  }
}

/// Disclosure copy: its own quiet style with a hairline above.
class Disclosure extends StatelessWidget {
  const Disclosure(this.text, {super.key, this.padding = const EdgeInsets.only(top: Sp.lg, bottom: Sp.sm)});
  final String text;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: context.c.line))),
          child: Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(text, style: context.t.disclosure)),
        ),
      );
}
