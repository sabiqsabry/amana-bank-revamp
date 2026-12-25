/// Small shared building blocks for the Plan and Insights features: page with a sticky action bar,
/// ledger figure rows, state pills, the amount sheet and the review -> authorise -> result money flow.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/dialog.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/rosette.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/components/stepper.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/page_transitions.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/money.dart';
import '../../l10n/strings.dart';
import '../../l10n/tr.dart';

/// "Illustrative. Not a Shariah ruling." plus an optional extra sentence, in the quiet disclosure style.
class IllustrativeNote extends StatelessWidget {
  const IllustrativeNote([this.extra, Key? key]) : super(key: key);
  final String? extra;
  @override
  Widget build(BuildContext context) =>
      Disclosure('${context.tr(Str.illustrative)}${extra == null ? '' : ' $extra'}', padding: EdgeInsets.only(top: Sp.xl, bottom: Sp.lg));
}

/// Small outlined "demo" tag. Words, not colour.
class DemoTag extends StatelessWidget {
  const DemoTag([this.label = 'demo', Key? key]) : super(key: key);
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(border: Border.all(color: c.outline), borderRadius: Rad.rXs),
      child: Text(label, style: context.t.caption.copyWith(fontSize: 11, color: c.muted)),
    );
  }
}

enum Tone { ok, warn, error, neutral, info }

/// Icon + words status chip (never colour alone).
class StatePill extends StatelessWidget {
  const StatePill(this.label, {super.key, this.tone = Tone.neutral});
  final String label;
  final Tone tone;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg, icon) = switch (tone) {
      Tone.ok => (c.profitSoft, c.profit, LucideIcons.circleCheck),
      Tone.warn => (c.warningSoft, c.warning, LucideIcons.clock),
      Tone.error => (c.errorSoft, c.error, LucideIcons.circleAlert),
      Tone.info => (c.primarySoft, c.onPrimarySoft, LucideIcons.info),
      Tone.neutral => (c.surfaceAlt, c.muted, LucideIcons.circle),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: Sp.sm, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: Rad.rPill),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        ExcludeSemantics(child: Icon(icon, size: 12, color: fg)),
        SizedBox(width: 4),
        // Wraps rather than truncating: a pill often carries an amount, which must always be readable in full.
        Flexible(child: Text(label, style: context.t.captionStrong.copyWith(color: fg))),
      ]),
    );
  }
}

/// A label on the left, a serif figure (or text) on the right, hairline below. Used in worksheets and tables.
class FigureRow extends StatelessWidget {
  const FigureRow(this.label, {super.key, this.minor, this.text, this.note, this.bold = false, this.signed = false, this.onTap, this.divider = true, this.trailingIcon, this.color, this.semanticValue});
  final String label;
  final int? minor;
  final String? text, note, semanticValue;
  final bool bold, signed, divider;
  final VoidCallback? onTap;
  final IconData? trailingIcon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final figure = minor != null
        ? MoneyText(minor!, size: bold ? 20 : 17, signed: signed, weight: bold ? FontWeight.w600 : FontWeight.w500, color: color)
        : Text(text ?? '', style: (bold ? t.bodyStrong : t.figure).copyWith(color: color), textAlign: TextAlign.end);
    final body = Padding(
      padding: EdgeInsets.symmetric(vertical: Sp.md),
      child: LayoutBuilder(builder: (context, box) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: bold ? t.bodyStrong : t.body),
            if (note != null) Padding(padding: EdgeInsets.only(top: 2), child: Text(note!, style: t.caption)),
          ]),
        ),
        SizedBox(width: Sp.md),
        ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6), child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerEnd, child: figure)),
        if (trailingIcon != null) Padding(padding: EdgeInsetsDirectional.only(start: Sp.sm), child: Icon(trailingIcon, size: 16, color: c.muted)),
      ])),
    );
    final decorated = DecoratedBox(decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: c.line)) : null), child: ConstrainedBox(constraints: BoxConstraints(minHeight: 52), child: body));
    if (onTap == null) return Semantics(container: true, child: decorated);
    return Tappable(onTap: onTap, scale: 0.99, radius: Rad.sm, minSize: 52, child: SizedBox(width: double.infinity, child: decorated));
  }
}

/// Page with an optional pinned action bar at the bottom (surface, hairline above, safe area aware).
class PlanPage extends StatelessWidget {
  const PlanPage({super.key, required this.title, required this.slivers, this.subtitle, this.bar, this.onRefresh, this.actions = const [], this.controller});
  final String title;
  final String? subtitle;
  final List<Widget> slivers;
  final Widget? bar;
  final Future<void> Function()? onRefresh;
  final List<Widget> actions;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final offline = context.repo.sim.offline;
    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(children: [
        PageScaffold(
          title: title, subtitle: subtitle, onRefresh: onRefresh, actions: actions, controller: controller, showBack: Navigator.of(context).canPop(),
          banner: offline ? AmanaBanner(text: context.tr(Str.offlineBanner), kind: BannerKind.offline) : null,
          slivers: [
            ...slivers,
            SliverToBoxAdapter(child: SizedBox(height: bar == null ? Sp.xxxl : 104 + bottom)),
          ],
        ),
        if (bar != null)
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: Container(
              decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.line))),
              padding: EdgeInsets.fromLTRB(Sp.gutter, Sp.md, Sp.gutter, Sp.md + bottom),
              child: Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: kMaxContentWidth), child: bar)),
            ),
          ),
      ]),
    );
  }
}

/// Wraps content in the standard gutter for a sliver list.
SliverPadding gutterSliver(List<Widget> children) => SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: Sp.gutter),
      sliver: SliverList(delegate: SliverChildListDelegate(children)),
    );

/// `getter` shows an EmptyState when the id no longer exists.
Widget missing(BuildContext context, String title) => PlanPage(
      title: title,
      slivers: [SliverToBoxAdapter(child: EmptyState(title: tl('This is no longer here'), body: tl('It may have been closed or moved. Go back and pick another.'), icon: LucideIcons.searchX))],
    );

Route<T> flowRoute<T>(Widget page) => amanaRoute<T>(page, fullscreenDialog: true);

// ---------------------------------------------------------------------------------------------- amount sheet

/// Asks for one amount. Returns minor units or null when dismissed. [initial] pre-fills.
Future<int?> showAmountSheet(BuildContext context, {required String title, String? body, int? initial, String? label, String? actionLabel, int? max, String? maxMessage, bool allowZero = false}) {
  final ctl = TextEditingController(text: initial == null || initial == 0 ? '' : _plain(initial));
  return showAmanaSheet<int>(context, semanticLabel: title, builder: (ctx) {
    return StatefulBuilder(builder: (ctx, set) {
      final v = Money.parse(ctl.text);
      String? err;
      if (v != null && max != null && v > max) err = maxMessage ?? tl('The most you can use here is {0}.', [Money.format(max)]);
      final valid = v != null && err == null && (allowZero || v > 0);
      return SheetScaffold(
        title: title,
        footer: AmanaButton(label: actionLabel ?? tl('Save'), onPressed: valid ? () => Navigator.of(ctx).pop(v) : null),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (body != null) Padding(padding: EdgeInsets.only(bottom: Sp.lg), child: Text(body, style: ctx.t.body.copyWith(color: ctx.c.muted))),
          AmountField(label: label ?? tl('Amount'), controller: ctl, autofocus: true, error: err, onMinorChanged: (_) => set(() {})),
          SizedBox(height: Sp.md),
        ]),
      );
    });
  });
}

String _plain(int minor) {
  final (m, c) = Money.parts(minor);
  final major = m.replaceAll(',', '');
  return c == '00' ? major : '$major.$c';
}

// ---------------------------------------------------------------------------------------------- money flow

class FlowResult {
  FlowResult({required this.title, required this.message, required this.reference, required this.amountMinor, this.balanceBeforeMinor, this.balanceAfterMinor, this.rows = const [], this.moved = true});
  final String title, message, reference;
  final int amountMinor;
  final int? balanceBeforeMinor, balanceAfterMinor;
  final List<(String, String)> rows;
  /// False when the flow only set something up (no money moved today).
  final bool moved;
}

/// Review -> authorise (two-step confirm) -> result with the Settle motion.
/// Never moves money by itself: the user reviews, taps authorise, then confirms in a dialog.
class MoneyFlowScreen extends StatefulWidget {
  const MoneyFlowScreen({
    super.key, required this.title, required this.headline, required this.amountMinor, required this.lines, required this.run, this.notes = const [],
    this.authoriseLabel, this.confirmBody, this.balanceLabel, this.beforeMinor, this.extraReview, this.credit = false,
  });
  final String title, headline;
  final int amountMinor;
  final List<(String, String)> lines;
  final List<String> notes;
  final Future<FlowResult> Function() run;
  final String? authoriseLabel, confirmBody;
  final String? balanceLabel;
  final int? beforeMinor;
  final Widget? extraReview;
  /// True when the amount is released back to free-to-spend (balance goes up).
  final bool credit;

  @override
  State<MoneyFlowScreen> createState() => _MoneyFlowScreenState();
}

class _MoneyFlowScreenState extends State<MoneyFlowScreen> {
  FlowResult? _result;
  bool _busy = false;
  String? _error;

  Future<void> _authorise() async {
    final ok = await showAmanaDialog(context,
        title: tl('Authorise this payment?'), body: widget.confirmBody ?? tl('This moves {0} from your account now. Nothing has been taken yet.', [Money.format(widget.amountMinor)]), confirmLabel: tl('Authorise'), cancelLabel: tl('Not yet'));
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await widget.run();
      if (!mounted) return;
      Haptics.success();
      setState(() {
        _result = r;
        _busy = false;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      Haptics.error();
      setState(() {
        _busy = false;
        _error = e is OfflineException ? tl('You are offline. Nothing was sent and no money moved. Check your connection and try again.') : tl('{0} No money moved.', [e.message]);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final r = _result;
    if (r != null) return _ResultView(result: r, onDone: () => Navigator.of(context).pop(true));
    return PlanPage(
      title: widget.title,
      slivers: [
        gutterSliver([
          StepperBar(current: 0, labels: ['Review', tl('Authorise'), tl('Result')]),
          SizedBox(height: Sp.xl),
          Text(widget.headline, style: t.body.copyWith(color: c.muted)),
          SizedBox(height: Sp.xs),
          MoneyText(widget.amountMinor, size: 40, weight: FontWeight.w600),
          SizedBox(height: Sp.lg),
          for (final (i, l) in widget.lines.indexed) FigureRow(l.$1, text: l.$2, divider: i < widget.lines.length - 1 || widget.beforeMinor != null),
          if (widget.beforeMinor != null) FigureRow(widget.balanceLabel ?? tl('Free to spend after'), minor: widget.credit ? widget.beforeMinor! + widget.amountMinor : widget.beforeMinor! - widget.amountMinor, note: tl('Now {0}', [Money.format(widget.beforeMinor!)]), divider: false),
          if (widget.extraReview != null) widget.extraReview!,
          SizedBox(height: Sp.lg),
          for (final n in widget.notes) Padding(padding: EdgeInsets.only(bottom: Sp.sm), child: Text(n, style: t.labelMuted)),
          if (_error != null) Padding(padding: EdgeInsets.only(top: Sp.md), child: AmanaBanner(text: _error!, kind: BannerKind.error, title: tl('Could not complete'))),
          IllustrativeNote(),
        ]),
      ],
      bar: AmanaButton(label: widget.authoriseLabel ?? tl('Authorise {0}', [Money.format(widget.amountMinor)]), loading: _busy, onPressed: _authorise),
    );
  }
}

class _ResultView extends StatefulWidget {
  const _ResultView({required this.result, required this.onDone});
  final FlowResult result;
  final VoidCallback onDone;
  @override
  State<_ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<_ResultView> {
  late int _shown = widget.result.balanceBeforeMinor ?? widget.result.balanceAfterMinor ?? 0;

  @override
  void initState() {
    super.initState();
    // The Settle: the balance re-counts to its new value once the page is on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = widget.result.balanceAfterMinor ?? _shown);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final r = widget.result;
    return PlanPage(
      title: r.title,
      slivers: [
        gutterSliver([
          StepperBar(current: 2, labels: ['Review', tl('Authorise'), tl('Result')]),
          SizedBox(height: Sp.lg),
          Stack(alignment: Alignment.topCenter, children: [
            Positioned.fill(child: ClipRect(child: Align(alignment: Alignment.topCenter, child: RosetteDraw(place: RosettePlace.receipt, size: 300, opacity: 0.18)))),
            Padding(
              padding: EdgeInsets.symmetric(vertical: Sp.xl),
              child: Column(children: [
                Container(width: 56, height: 56, decoration: BoxDecoration(color: c.profitSoft, shape: BoxShape.circle), child: Icon(LucideIcons.check, color: c.profit, size: 28)),
                SizedBox(height: Sp.lg),
                Semantics(liveRegion: true, header: true, child: Text(r.message, style: t.h3, textAlign: TextAlign.center)),
                SizedBox(height: Sp.md),
                MoneyText(r.amountMinor, size: 40, weight: FontWeight.w600),
              ]),
            ),
          ]),
          if (r.balanceAfterMinor != null) FigureRowSettle(label: tl('Free to spend now'), minor: _shown),
          for (final l in r.rows) FigureRow(l.$1, text: l.$2),
          FigureRow(tl('Reference'), text: r.reference, divider: false),
          SizedBox(height: Sp.md),
          Text(r.moved ? tl('Money has moved. A record is in your history. You can keep this reference.') : tl('No money has moved yet. You can change or stop this at any time.'), style: t.labelMuted),
          const IllustrativeNote(),
        ]),
      ],
      bar: AmanaButton(label: context.tr(Str.done), onPressed: widget.onDone),
    );
  }
}

/// Like [FigureRow] but with the Settle count on [minor] changes.
class FigureRowSettle extends StatelessWidget {
  const FigureRowSettle({super.key, required this.label, required this.minor});
  final String label;
  final int minor;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.c.line))),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.md),
          child: Row(children: [Expanded(child: Text(label, style: context.t.body)), MoneyText(minor, size: 20, settle: true, weight: FontWeight.w600)]),
        ),
      );
}

/// Runs [f] and shows a toast for repository errors; returns null on error.
Future<T?> guarded<T>(BuildContext context, Future<T> Function() f) async {
  try {
    return await f();
  } on RepositoryException catch (e) {
    Haptics.error();
    if (context.mounted) AmanaToast.show(context, e is OfflineException ? tl('You are offline. Nothing was changed.') : e.message, kind: BannerKind.error);
    return null;
  }
}

/// An editorial row: serif title, status line under it, an optional right figure, hairline. Not a card.
class EditorialRow extends StatelessWidget {
  const EditorialRow({super.key, required this.title, required this.status, this.figure, this.figureCaption, this.onTap, this.tone = Tone.neutral, this.toneLabel, this.semanticLabel, this.leadingIndex, this.divider = true});
  /// Set false when the caller adds more to the same entry and draws the rule after it.
  final bool divider;
  final String title, status;
  final Widget? figure;
  final String? figureCaption, toneLabel, semanticLabel, leadingIndex;
  final VoidCallback? onTap;
  final Tone tone;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    // A long name takes the full width and its figure moves underneath, instead of wrapping word by word.
    final stacked = figure != null && title.length > 18;
    final amount = figure == null
        ? null
        : Column(crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [figure!, if (figureCaption != null) Text(figureCaption!, style: t.caption)]);
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: Sp.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: Text(title, style: t.h3.copyWith(fontSize: 24))),
          if (amount != null && !stacked) ...[
            const SizedBox(width: Sp.md),
            Flexible(child: amount),
          ],
          Padding(padding: const EdgeInsetsDirectional.only(start: Sp.sm), child: Icon(LucideIcons.chevronRight, size: 18, color: c.muted)),
        ]),
        const SizedBox(height: Sp.xs),
        Padding(padding: const EdgeInsetsDirectional.only(end: Sp.xl), child: Text(status, style: t.body.copyWith(color: c.muted))),
        if (stacked) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: amount),
        if (toneLabel != null) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Align(alignment: AlignmentDirectional.centerStart, child: StatePill(toneLabel!, tone: tone))),
      ]),
    );
    final deco = DecoratedBox(decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: c.line)) : null), child: body);
    return Tappable(onTap: onTap, scale: 0.99, radius: Rad.sm, minSize: 72, semanticLabel: semanticLabel ?? '$title. $status', excludeSemantics: true, child: SizedBox(width: double.infinity, child: deco));
  }
}

/// A collapsible "how this was worked out" block with a table.
class HowItWorks extends StatefulWidget {
  const HowItWorks({super.key, required this.title, required this.children, this.initiallyOpen = false});
  final String title;
  final List<Widget> children;
  final bool initiallyOpen;
  @override
  State<HowItWorks> createState() => _HowItWorksState();
}

class _HowItWorksState extends State<HowItWorks> {
  late bool _open = widget.initiallyOpen;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Tappable(
        onTap: () => setState(() => _open = !_open),
        semanticLabel: widget.title, selected: _open, semanticHint: _open ? tl('Collapse') : tl('Expand'), excludeSemantics: true, radius: Rad.sm, minSize: 52,
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
          child: SizedBox(
            width: double.infinity, height: 52,
            child: Row(children: [
              Icon(LucideIcons.calculator, size: 18, color: c.primary),
              const SizedBox(width: Sp.md),
              Expanded(child: Text(widget.title, style: t.bodyStrong.copyWith(color: c.primary))),
              Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: c.muted),
            ]),
          ),
        ),
      ),
      Motion.reduce(context)
          ? (_open ? Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children)) : const SizedBox(width: double.infinity))
          : AnimatedSize(duration: Motion.dur(context, Motion.base), curve: Motion.ease, alignment: Alignment.topCenter, child: _open ? Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children)) : const SizedBox(width: double.infinity)),
    ]);
  }
}

/// Section title + hairline-separated children (no card).
Widget planSection(String title, List<Widget> children, {String? action, VoidCallback? onAction}) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(title, action: action, onAction: onAction),
      ...children,
    ]);

/// "Ramadan in N days" with the gold signal stripe. Date is approximate (moon sighting).
class RamadanStrip extends StatelessWidget {
  const RamadanStrip({super.key, required this.days, required this.date});
  final int days;
  final String date;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Semantics(
      container: true, label: tl('Ramadan begins about {0}, in {1} days. Moon sighting can move it by a day.', [date, days]),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Sp.xs, 0, Sp.xs, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2, right: Sp.md), child: Icon(LucideIcons.moon, size: 20, color: c.primary)),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tl('Ramadan in {0} days', [days]), style: t.bodyStrong),
            Text(tl('Begins about {0} (≈, moon sighting).', [date]), style: t.labelMuted),
          ])),
        ]),
      ),
    );
  }
}
