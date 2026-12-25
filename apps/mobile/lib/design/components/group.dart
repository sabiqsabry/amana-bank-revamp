/// The one container for content: an inset, rounded surface with hairlines between its rows.
/// Every section on every screen uses it, so no screen can invent its own card.
library;

import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';
import 'button.dart';
import 'feedback.dart';
import 'section_header.dart';

/// Tells rows they are inside a [Group], which draws the dividers itself.
class GroupScope extends InheritedWidget {
  const GroupScope({super.key, required super.child});
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<GroupScope>() != null;
  @override
  bool updateShouldNotify(GroupScope oldWidget) => false;
}

class Group extends StatelessWidget {
  const Group({super.key, required this.children, this.padding = const EdgeInsets.symmetric(horizontal: Sp.lg), this.dividers = true});
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final bool dividers;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // Only a group that draws its own hairlines tells rows to drop theirs.
    final box = Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rLg, border: c.isDark ? Border.all(color: c.line) : null),
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0 && dividers) Divider(height: 1, thickness: 1, color: c.line),
            child,
          ],
        ]),
      );
    return dividers ? GroupScope(child: box) : box;
  }
}

/// Turns a flat page (header, things, header, things) into grouped sections: whatever follows a [SectionHeader]
/// sits on one surface until the next header. Spacers, footnotes and a lone button or notice stay outside.
List<Widget> grouped(List<Widget> children) {
  final out = <Widget>[];
  List<Widget>? open;
  void close() {
    final body = open;
    open = null;
    if (body == null) return;
    bool gap(Widget w) => w is SizedBox && w.child == null;
    var from = 0, to = body.length;
    while (from < to && gap(body[from])) { from++; }
    while (to > from && gap(body[to - 1])) { to--; }
    final content = body.sublist(from, to);
    final alone = content.every((w) => gap(w) || w is AmanaButton || w is AmanaBanner || w is Group || w is Section);
    if (content.isNotEmpty) {
      out.addAll(alone ? content : [Group(dividers: false, padding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: Sp.sm), children: content)]);
    }
    out.addAll(body.sublist(to));
  }

  for (final w in children) {
    if (w is SectionHeader) {
      close();
      out.add(w);
      open = [];
    } else if (open == null || w is Disclosure) {
      close();
      out.add(w);
    } else {
      open!.add(w);
    }
  }
  close();
  return out;
}

/// A titled [Group]: the unit every screen is built from.
class Section extends StatelessWidget {
  const Section({super.key, this.title, this.action, this.onAction, required this.children, this.footer});
  final String? title, action, footer;
  final VoidCallback? onAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null) SectionHeader(title!, action: action, onAction: onAction) else const SizedBox(height: Sp.lg),
        Group(children: children),
        if (footer != null) Padding(padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, 0), child: Text(footer!, style: context.t.disclosure)),
      ]);
}

/// The same grouped surface for long, lazily built lists (history, payees, billers).
class GroupSliver extends StatelessWidget {
  const GroupSliver({super.key, required this.sliver});
  final Widget sliver;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.lg),
      sliver: DecoratedSliver(
        decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rLg, border: dark ? Border.all(color: c.line) : null),
        sliver: SliverPadding(padding: const EdgeInsets.symmetric(horizontal: Sp.lg), sliver: sliver),
      ),
    );
  }
}
