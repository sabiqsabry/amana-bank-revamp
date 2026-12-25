/// Small shared pieces of the Pay screens: page frame with a pinned action bar, the amount display and
/// number pad, fact rows, pickers, the undo bar and date labels. Feature-local; reuse design/ for everything else.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../design/components/dialog.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/sheet.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/tr.dart';

/// Page frame: collapsing serif title, scrolling body, and an optional pinned bar above the keyboard.
class PayPage extends StatelessWidget {
  const PayPage({super.key, required this.title, required this.slivers, this.bar, this.leading, this.subtitle, this.actions = const [], this.onRefresh, this.showBack});
  final String title;
  final String? subtitle;
  final List<Widget> slivers;
  final Widget? bar;
  final Widget? leading;
  final List<Widget> actions;
  final Future<void> Function()? onRefresh;
  final bool? showBack;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.bg,
      body: Column(children: [
        Expanded(child: PageScaffold(title: title, subtitle: subtitle, leading: leading, actions: actions, onRefresh: onRefresh, showBack: showBack, slivers: slivers)),
        if (bar != null)
          Container(
            decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.line))),
            padding: EdgeInsets.fromLTRB(Sp.gutter, Sp.md, Sp.gutter, Sp.md + MediaQuery.paddingOf(context).bottom),
            child: Center(heightFactor: 1, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: kMaxContentWidth), child: bar)),
          ),
      ]),
    );
  }
}

/// A padded sliver box with the standard gutter.
Widget gutter(Widget child, {double top = 0, double bottom = 0}) => SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(Sp.gutter, top, Sp.gutter, bottom), child: child));

/// `Thu 24 Dec 2026 · ≈ 14 Rajab 1448` (Hijri marked approximate: tabular calendar).
String dateWithHijri(Ymd d) {
  final h = HijriDate.fromGregorian(d);
  return '${Dates.weekdayName(d.weekday)} ${Dates.format(d)} · \u2248 ${h.formatShort()}';
}

String dateShort(Ymd d) => '${Dates.weekdayName(d.weekday)} ${Dates.short(d)}';

/// A label/value line on the review and receipt. Wraps long values; value is selectable-looking, not a control.
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.value, {super.key, this.detail, this.mono = false, this.strong = false, this.trailing, this.divider = true, this.valueColor});
  final String label, value;
  final String? detail;
  final bool mono, strong, divider;
  final Widget? trailing;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final vStyle = (mono ? t.mono.copyWith(color: c.ink) : (strong ? t.bodyStrong : t.body)).copyWith(color: valueColor);
    return Semantics(
      container: true, label: '$label: $value${detail == null ? '' : '. $detail'}', excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: c.line)) : null),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: Sp.md),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Flexible(flex: 2, child: Text(label, style: t.labelMuted)),
            SizedBox(width: Sp.md),
            // Values line up on the trailing edge, so a column of facts reads like a statement.
            Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(value, style: vStyle, textAlign: TextAlign.end),
              if (detail != null) Padding(padding: EdgeInsets.only(top: 2), child: Text(detail!, style: t.caption, textAlign: TextAlign.end)),
            ])),
            if (trailing != null) Padding(padding: EdgeInsetsDirectional.only(start: Sp.sm), child: trailing),
          ]),
        ),
      ),
    );
  }
}

/// Small text action ("Edit", "Change") with a 44 px hit area.
class TextAction extends StatelessWidget {
  const TextAction(this.label, {super.key, required this.onTap, this.semanticLabel});
  final String label;
  final VoidCallback onTap;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) => Tappable(
        onTap: onTap, semanticLabel: semanticLabel ?? label, excludeSemantics: true, radius: Rad.sm,
        child: Padding(padding: EdgeInsets.symmetric(horizontal: Sp.sm), child: Text(label, style: context.t.label.copyWith(color: context.c.primary, fontWeight: FontWeight.w600))),
      );
}

// ------------------------------------------------------------------ amount entry

/// Formats the typed string for display: groups the integer part, keeps the decimals exactly as typed.
String groupTyped(String raw) {
  if (raw.isEmpty) return '0';
  final parts = raw.split('.');
  final ip = parts[0].isEmpty ? '0' : parts[0];
  final b = StringBuffer();
  for (var i = 0; i < ip.length; i++) {
    if (i > 0 && (ip.length - i) % 3 == 0) b.write(',');
    b.write(ip[i]);
  }
  return parts.length > 1 ? '$b.${parts[1]}' : b.toString();
}

/// Applies a pad key to the typed string. Digits and one point, 2 decimals max, 9 integer digits, no leading zeros.
String applyPadKey(String cur, String key) {
  if (key == '<') return cur.isEmpty ? cur : cur.substring(0, cur.length - 1);
  if (key == '.') {
    if (cur.contains('.')) return cur;
    return cur.isEmpty ? '0.' : '$cur.';
  }
  final dot = cur.indexOf('.');
  if (dot >= 0) return cur.length - dot > 2 ? cur : '$cur$key';
  if (cur == '0') return key == '0' ? cur : key;
  if (cur.length >= 9) return cur;
  return '$cur$key';
}

/// The big serif amount. Shows the typed text, dims the placeholder, never the only record of the value:
/// the semantics label speaks it in rupees and cents.
class AmountDisplay extends StatelessWidget {
  const AmountDisplay({super.key, required this.text, this.error = false, this.label});
  final String text;
  final bool error;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final minor = Money.parse(text);
    final empty = text.isEmpty;
    final color = error ? c.error : (empty ? c.muted : c.ink);
    return Semantics(
      label: '${label ?? tl('Amount')}: ${minor == null ? 'nothing entered' : Money.spoken(minor)}', liveRegion: true, excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: Sp.sm),
        child: FittedBox(
          fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart,
          child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text('${Money.currency}\u2009', key: ValueKey('amount-code'), style: t.money(22, color: c.muted)),
            Text(groupTyped(text), key: ValueKey('amount-text'), style: t.money(52, color: color, w: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

/// Our own numeric pad: 3 x 4, 52 px keys, tick haptic, hit area >= 44, semantic labels.
class AmountPad extends StatelessWidget {
  const AmountPad({super.key, required this.onKey});
  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    Widget key(String k) {
      final isBack = k == '<';
      return Expanded(
        child: Padding(
          padding: EdgeInsets.all(2),
          child: Tappable(
            key: ValueKey('pad-$k'),
            onTap: () { Haptics.tick(); onKey(k); },
            onLongPress: isBack ? () { Haptics.tick(); onKey('clear'); } : null,
            semanticLabel: isBack ? tl('Delete') : (k == '.' ? tl('Decimal point') : k), minSize: 52, radius: Rad.md, scale: 0.95, excludeSemantics: true,
            child: SizedBox(
              height: 52, width: double.infinity,
              child: Center(child: isBack ? Icon(LucideIcons.delete, size: 24, color: c.ink) : Text(k, style: t.money(28, w: FontWeight.w500))),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true, label: tl('Number pad'),
      child: Column(children: [
        for (final row in [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['.', '0', '<']]) Row(children: [for (final k in row) key(k)]),
      ]),
    );
  }
}

// ------------------------------------------------------------------ chips and pickers

class ChoiceChipX extends StatelessWidget {
  const ChoiceChipX(this.label, {super.key, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Tappable(
      onTap: () { Haptics.tick(); onTap(); }, semanticLabel: label, selected: selected, radius: Rad.pill, excludeSemantics: true,
      child: Container(
        constraints: BoxConstraints(minHeight: 40),
        padding: EdgeInsets.symmetric(horizontal: Sp.lg, vertical: Sp.sm),
        decoration: BoxDecoration(color: selected ? c.primarySoft : c.surface, borderRadius: Rad.rPill, border: Border.all(color: selected ? c.primary : c.outline, width: selected ? 1.5 : 1)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (selected) Padding(padding: EdgeInsets.only(right: 6), child: Icon(LucideIcons.check, size: 14, color: c.onPrimarySoft)),
          if (icon != null && !selected) Padding(padding: EdgeInsets.only(right: 6), child: Icon(icon, size: 14, color: c.muted)),
          Flexible(child: Text(label, style: t.label.copyWith(color: selected ? c.onPrimarySoft : c.ink, fontWeight: selected ? FontWeight.w600 : FontWeight.w500))),
        ]),
      ),
    );
  }
}

/// A searchable single-choice list in a sheet. Returns the chosen string.
Future<String?> pickFromList(BuildContext context, {required String title, required List<String> items, String? selected, String? searchLabel}) {
  return showAmanaSheet<String>(context, semanticLabel: title, builder: (ctx) => _PickerSheet(title: title, items: items, selected: selected, searchLabel: searchLabel ?? tl('Search')));
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({required this.title, required this.items, required this.selected, required this.searchLabel});
  final String title, searchLabel;
  final List<String> items;
  final String? selected;
  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final shown = widget.items.where((e) => e.toLowerCase().contains(_q.trim().toLowerCase())).toList();
    return SheetScaffold(
      title: widget.title,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: Column(children: [
          AmanaTextField(label: widget.searchLabel, hint: tl('Type to filter'), onChanged: (v) => setState(() => _q = v), prefix: Icon(LucideIcons.search, size: 18, color: c.muted)),
          SizedBox(height: Sp.sm),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text(tl('Nothing matches "{0}".', [_q]), style: context.t.labelMuted))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (_, i) => ListRow(
                      title: shown[i], minHeight: 52, chevron: false, divider: i < shown.length - 1, onTap: () => Navigator.of(context).pop(shown[i]),
                      trailing: shown[i] == widget.selected ? Icon(LucideIcons.check, size: 18, color: c.primary, semanticLabel: tl('Selected')) : null,
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}

/// A tappable form-field look-alike that opens a picker (bank, branch, account, date).
class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.label, required this.value, required this.onTap, this.placeholder, this.error, this.leading});
  final String label;
  final String? value, error;
  final String? placeholder;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: EdgeInsets.only(bottom: Sp.xs), child: Text(label, style: t.label)),
      Tappable(
        onTap: onTap, semanticLabel: '$label: ${value ?? placeholder ?? tl('Choose')}', excludeSemantics: true, radius: Rad.md, minSize: 52,
        child: Container(
          width: double.infinity, constraints: BoxConstraints(minHeight: 52), padding: EdgeInsets.symmetric(horizontal: Sp.md, vertical: Sp.sm),
          decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rMd, border: Border.all(color: error != null ? c.error : c.outline, width: 1.5)),
          child: Row(children: [
            if (leading != null) ...[leading!, SizedBox(width: Sp.sm)],
            Expanded(child: Text(value ?? placeholder ?? tl('Choose'), style: t.body.copyWith(color: value == null ? c.muted : c.ink))),
            Icon(LucideIcons.chevronsUpDown, size: 18, color: c.muted),
          ]),
        ),
      ),
      if (error != null)
        Padding(padding: EdgeInsets.only(top: Sp.xs), child: Row(children: [Icon(LucideIcons.circleAlert, size: 14, color: c.error), SizedBox(width: Sp.xs), Expanded(child: Text(error!, style: t.label.copyWith(color: c.error)))])),
    ]);
  }
}

/// Choose a funding account (non-term accounts), showing what is free to spend.
Future<Account?> pickAccount(BuildContext context, {required List<Account> accounts, String? selectedId, String? title}) {
  title ??= tl('Pay from');
  return showAmanaSheet<Account>(context, semanticLabel: title, builder: (ctx) {
    final c = ctx.c;
    return SheetScaffold(
      title: title,
      child: Column(children: [
        for (final (i, a) in accounts.indexed)
          ListRow(
            title: a.name, subtitle: tl('{0} · {1} free to spend', [a.maskedNumber, Money.format(a.freeToSpendMinor)]), divider: i < accounts.length - 1, minHeight: 64, chevron: false,
            semanticLabel: tl('{0}, {1}, {2} free to spend{3}', [a.name, a.maskedNumber, Money.spoken(a.freeToSpendMinor), a.id == selectedId ? ', selected' : '']),
            onTap: () => Navigator.of(ctx).pop(a),
            trailing: a.id == selectedId ? Icon(LucideIcons.check, size: 18, color: c.primary) : null,
          ),
      ]),
    );
  });
}

// ------------------------------------------------------------------ undo bar

/// A bottom bar with an Undo action, for reversible deletes. [onExpire] runs if the user does not undo.
class UndoBar {
  static OverlayEntry? _entry;
  static Timer? _timer;
  static VoidCallback? _expire;

  /// Dismisses a showing bar, committing its pending action immediately.
  static void flush() {
    final e = _expire;
    _timer?.cancel();
    _entry?.remove();
    _entry = null;
    _expire = null;
    e?.call();
  }

  static void show(BuildContext context, {required String message, required VoidCallback onUndo, required VoidCallback onExpire, Duration duration = const Duration(seconds: 5)}) {
    flush();
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    void close() { _timer?.cancel(); entry.remove(); if (_entry == entry) _entry = null; }
    entry = OverlayEntry(builder: (ctx) => _UndoView(message: message, onUndo: () { _expire = null; close(); onUndo(); }));
    _entry = entry;
    _expire = onExpire;
    overlay.insert(entry);
    announce(context, tl('{0}. Undo available.', [message]));
    _timer = Timer(duration, () { _expire = null; close(); onExpire(); });
  }
}

class _UndoView extends StatelessWidget {
  const _UndoView({required this.message, required this.onUndo});
  final String message;
  final VoidCallback onUndo;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Positioned(
      left: Sp.lg, right: Sp.lg, bottom: MediaQuery.paddingOf(context).bottom + Sp.lg,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 480),
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              padding: EdgeInsets.only(left: Sp.lg, right: Sp.xs),
              decoration: BoxDecoration(color: c.ink, borderRadius: Rad.rMd),
              child: Row(children: [
                Expanded(child: Padding(padding: EdgeInsets.symmetric(vertical: Sp.md), child: Text(message, style: t.label.copyWith(color: c.bg)))),
                Tappable(
                  onTap: onUndo, semanticLabel: tl('Undo'), excludeSemantics: true, radius: Rad.sm, minSize: 48,
                  child: Padding(padding: EdgeInsets.symmetric(horizontal: Sp.lg), child: Text(tl('Undo'), style: t.label.copyWith(color: c.primarySoft, fontWeight: FontWeight.w700))),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ misc

/// A short note under a section, in the quiet disclosure style.
class Note extends StatelessWidget {
  const Note(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(top: Sp.sm), child: Text(text, style: context.t.disclosure));
}

/// Confirms a destructive action with the standard dialog.
Future<bool> confirmDestructive(BuildContext context, {required String title, required String body, required String confirmLabel}) =>
    showAmanaDialog(context, title: title, body: body, confirmLabel: confirmLabel, destructive: true, cancelLabel: tl('Keep it'));

/// The payee/merchant/biller leading monogram.
Widget leadMono(String name, {IconData? icon, double size = 44}) => Monogram(name, icon: icon, size: size);

Future<void> copyText(BuildContext context, String text, {String? done}) async {
  done ??= tl('Copied');
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) AmanaToast.show(context, done, kind: BannerKind.success);
}

/// Offline banner for the money screens (payments are paused).
Widget? offlineBanner(BuildContext context) => context.repo.sim.offline ? AmanaBanner(kind: BannerKind.offline, text: tl('You are offline. Nothing can be sent until you reconnect. What you entered is kept.')) : null;

Duration pickDur(BuildContext c) => Motion.dur(c, Motion.base);
