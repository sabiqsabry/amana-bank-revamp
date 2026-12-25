library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import '../tokens.dart';
import 'group.dart';
import 'tappable.dart';

/// A ledger row: optional leading, title + subtitle (+ [extra] such as contract chips), trailing figure.
/// Separated by hairlines, not cards. Merges into a single semantic node when tappable.
class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, this.subtitle, this.leading, this.trailing, this.extra, this.onTap, this.divider = true, this.chevron, this.semanticLabel, this.minHeight = 64, this.titleMaxLines = 2, this.padding});
  final String title;
  final String? subtitle;
  final Widget? leading, trailing, extra;
  final VoidCallback? onTap;
  final bool divider;
  /// Defaults to true when [onTap] is set and there is no [trailing].
  final bool? chevron;
  final String? semanticLabel;
  final double minHeight;
  final int titleMaxLines;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final showChevron = chevron ?? (onTap != null && trailing == null);
    final row = Padding(
      padding: padding ?? const EdgeInsets.symmetric(vertical: Sp.md),
      child: LayoutBuilder(builder: (context, cons) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        ...?(leading == null ? null : [leading!, const SizedBox(width: Sp.md)]),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.bodyStrong, maxLines: titleMaxLines, overflow: TextOverflow.ellipsis),
            if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, style: t.labelMuted, maxLines: 2, overflow: TextOverflow.ellipsis)),
            ?extra,
          ]),
        ),
        // The trailing figure may take at most about half the row, so the title always keeps room at large text.
        if (trailing != null) ...[const SizedBox(width: Sp.md), ConstrainedBox(constraints: BoxConstraints(maxWidth: cons.maxWidth * 0.5), child: trailing!)],
        if (showChevron) Padding(padding: const EdgeInsetsDirectional.only(start: Sp.sm), child: Icon(LucideIcons.chevronRight, size: 18, color: c.muted)),
      ])),
    );
    final body = ConstrainedBox(constraints: BoxConstraints(minHeight: minHeight), child: Align(alignment: Alignment.centerLeft, child: row));
    final decorated = DecoratedBox(
      decoration: BoxDecoration(border: divider && !GroupScope.of(context) ? Border(bottom: BorderSide(color: c.line)) : null),
      child: body,
    );
    if (onTap == null) return Semantics(container: true, label: semanticLabel, child: decorated);
    return Tappable(onTap: onTap, scale: 0.99, radius: Rad.sm, minSize: minHeight, semanticLabel: semanticLabel, excludeSemantics: semanticLabel != null, child: SizedBox(width: double.infinity, child: decorated));
  }
}

/// Circular monogram leading for payees/merchants (initials, not emoji).
class Monogram extends StatelessWidget {
  const Monogram(this.text, {super.key, this.size = 40, this.icon});
  final String text;
  final double size;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final initials = text.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).map((e) => e.characters.first.toUpperCase()).join();
    return ExcludeSemantics(
      child: Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
        child: icon != null ? Icon(icon, size: size * 0.45, color: c.onPrimarySoft) : Text(initials, style: context.t.captionStrong.copyWith(color: c.onPrimarySoft, fontSize: size * 0.34)),
      ),
    );
  }
}
