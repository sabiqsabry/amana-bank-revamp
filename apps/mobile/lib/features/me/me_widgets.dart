// Small widgets shared by the Me screens (owner: me). Built from design/ tokens and components only.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/feedback.dart';
import '../../design/components/list_row.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/l10n.dart';

abstract final class MeFormat {
  /// "24 Dec 2026, 09:30" in the chosen language (Colombo wall time as given by the ISO string).
  static String dateTime(String iso, Lang l) => '${Dates.format(Ymd.parse(iso.substring(0, 10)), l)}, ${Dates.time(iso)}';
  static String date(String iso, Lang l) => Dates.format(Ymd.parse(iso.substring(0, 10)), l);
  static String hm(int minute) {
    final m = ((minute % 1440) + 1440) % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }
}

/// Copies [text] and confirms with a toast and a screen-reader announcement.
void copyWithToast(BuildContext context, String text, String message) {
  Clipboard.setData(ClipboardData(text: text));
  AmanaToast.show(context, message, kind: BannerKind.success);
}

/// A row with a soft round icon, used for room links. Merges into one semantic button.
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.icon, required this.title, this.subtitle, required this.onTap, this.badge, this.divider = true, this.semanticLabel});
  final IconData icon;
  final String title;
  final String? subtitle, semanticLabel;
  final VoidCallback onTap;
  /// Optional small trailing pill (e.g. unread count).
  final String? badge;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return ListRow(
      title: title, subtitle: subtitle, onTap: onTap, divider: divider, minHeight: 64, semanticLabel: semanticLabel ?? [title, if (subtitle != null) subtitle, if (badge != null) badge].join(', '),
      leading: ExcludeSemantics(child: Icon(icon, size: 22, color: c.primary)),
      trailing: badge == null
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), constraints: const BoxConstraints(minWidth: 24),
                decoration: BoxDecoration(color: c.primary, borderRadius: Rad.rPill),
                child: Text(badge!, textAlign: TextAlign.center, style: t.captionStrong.copyWith(color: c.onPrimary)),
              ),
              Padding(padding: const EdgeInsetsDirectional.only(start: Sp.sm), child: Icon(LucideIcons.chevronRight, size: 18, color: c.muted)),
            ]),
    );
  }
}

/// A quiet tinted note with an optional bold heading. The heading says what it is, so colour is never the only signal.
class NoteBlock extends StatelessWidget {
  const NoteBlock({super.key, this.title, required this.body, this.warn = false, this.child});
  final String? title;
  final String body;
  final bool warn;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.md, Sp.lg, Sp.md),
      decoration: BoxDecoration(color: warn ? c.warningSoft : c.surfaceAlt, borderRadius: Rad.rMd),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null) Padding(padding: const EdgeInsets.only(bottom: 2), child: Semantics(header: true, child: Text(title!, style: t.bodyStrong.copyWith(color: warn ? c.warning : c.ink)))),
        Text(body, style: t.label.copyWith(color: warn ? c.warning : c.ink, fontWeight: FontWeight.w400)),
        ?child,
      ]),
    );
  }
}

/// Small outlined tag: words, never colour alone.
class MeTag extends StatelessWidget {
  const MeTag(this.text, {super.key, this.icon, this.tone = MeTone.neutral});
  final String text;
  final IconData? icon;
  final MeTone tone;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg) = switch (tone) {
      MeTone.neutral => (c.surfaceAlt, c.muted),
      MeTone.good => (c.profitSoft, c.profit),
      MeTone.warn => (c.warningSoft, c.warning),
      MeTone.bad => (c.errorSoft, c.error),
      MeTone.brand => (c.primarySoft, c.onPrimarySoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: Rad.rPill),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
        Flexible(child: Text(text, style: context.t.captionStrong.copyWith(color: fg), maxLines: 2)),
      ]),
    );
  }
}

enum MeTone { neutral, good, warn, bad, brand }

/// Horizontal filter chips (single select). 44 pt tall, scrolls on narrow screens.
class FilterChips<T> extends StatelessWidget {
  const FilterChips({super.key, required this.items, required this.value, required this.onChanged});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: Sp.gutter), itemCount: items.length, separatorBuilder: (_, _) => const SizedBox(width: Sp.sm),
        itemBuilder: (context, i) {
          final (v, label) = items[i];
          final sel = v == value;
          return Center(
            child: Tappable(
              onTap: () => onChanged(v), selected: sel, semanticLabel: label, excludeSemantics: true, radius: Rad.pill, minSize: 44, scale: 0.97,
              child: Container(
                alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: 9),
                decoration: BoxDecoration(color: sel ? c.primarySoft : c.surface, borderRadius: Rad.rPill, border: Border.all(color: sel ? c.primary : c.outline.withValues(alpha: 0.6), width: sel ? 1.5 : 1)),
                child: Text(label, style: t.label.copyWith(color: sel ? c.onPrimarySoft : c.ink, fontWeight: sel ? FontWeight.w600 : FontWeight.w500)),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Multi-select chip (toggle) used for prayers.
class ToggleChip extends StatelessWidget {
  const ToggleChip({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Tappable(
      onTap: onTap, selected: selected, semanticLabel: label, excludeSemantics: true, radius: Rad.pill, minSize: 44, scale: 0.97,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40), padding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: 8),
        decoration: BoxDecoration(color: selected ? c.primarySoft : c.surface, borderRadius: Rad.rPill, border: Border.all(color: selected ? c.primary : c.outline.withValues(alpha: 0.6), width: selected ? 1.5 : 1)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (selected) ...[Icon(LucideIcons.check, size: 14, color: c.onPrimarySoft), const SizedBox(width: 6)],
          Text(label, style: t.label.copyWith(color: selected ? c.onPrimarySoft : c.ink, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
        ]),
      ),
    );
  }
}
