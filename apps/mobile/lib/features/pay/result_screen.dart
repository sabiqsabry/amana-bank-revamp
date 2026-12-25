// Result. Success plays the signature SETTLE: the amount drops 6 px into place, the balance recounts to its new
// value (480 ms) and the rosette draws once behind the receipt (700 ms). Reduced motion: a single 120 ms fade.
// Failure says why and what to do, and keeps the input. UNKNOWN says "Money has not been confirmed as moved.
// Do not retry yet.", offers a status check, and is protected by the idempotency key (no second send exists).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/money_text.dart';
import '../../design/components/rosette.dart';
import '../../design/components/sheet.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/money.dart';
import '../../domain/pay_rules.dart';
import '../../domain/rules.dart';
import 'pay_flow.dart';
import 'pay_widgets.dart';
import '../../l10n/tr.dart';

/// Plain-text receipt for copy and share.
String receiptText(TransferOutcome o, {required String fromName, String? status}) {
  final q = o.quote;
  final b = StringBuffer()
    ..writeln('Amãna (unofficial concept, demo data)')
    ..writeln(status ?? (o.status == OutcomeStatus.success ? tl('Payment receipt') : tl('Payment')))
    ..writeln(tl('Amount: {0}', [Money.format(o.draft.amountMinor)]))
    ..writeln('To: ${q.recipientName}${q.recipientDetail.isEmpty ? '' : ' (${q.recipientDetail})'}')
    ..writeln(tl('From: {0}', [fromName]))
    ..writeln(tl('Rail: {0}', [q.railName]))
    ..writeln(tl('Fee: {0}', [q.feeMinor == 0 ? 'none' : Money.format(q.feeMinor)]))
    ..writeln(tl('Reference: {0}', [o.reference]))
    ..writeln(tl('Date: {0} {1} (Colombo)', [Dates.format(Ymd.parse(o.at)), Dates.time(o.at)]));
  if (o.draft.purpose != null) b.writeln(tl('Purpose: {0}', [o.draft.purpose]));
  if (o.draft.note != null) b.writeln(tl('Note: {0}', [o.draft.note]));
  return b.toString().trimRight();
}

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.outcomeId});
  final String outcomeId;
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  TransferOutcome? _o;
  bool _checking = false, _saved = false;
  String? _checkedAt, _checkNote;
  bool _hapticDone = false;

  TransferOutcome? get o => _o ?? context.repo.outcome(widget.outcomeId);

  void _haptic(TransferOutcome x) {
    if (_hapticDone) return;
    _hapticDone = true;
    if (x.status == OutcomeStatus.success) {
      Haptics.success();
    } else {
      Haptics.error();
    }
  }

  Future<void> _check() async {
    setState(() { _checking = true; _checkNote = null; });
    try {
      final r = await context.repo.checkOutcome(widget.outcomeId);
      if (!mounted) return;
      setState(() {
        _o = r;
        _checking = false;
        _checkedAt = Dates.time(context.repo.nowIso);
        if (r.status != OutcomeStatus.success) _checkNote = tl('Still waiting for the receiving bank. Nothing is lost. Check again in a few minutes.');
      });
      if (r.status == OutcomeStatus.success) {
        _hapticDone = false;
        _haptic(r);
      }
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _checking = false; _checkNote = e.message; });
    }
  }

  void _done() => Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);

  Future<void> _savePayee(TransferOutcome x) async {
    final np = x.draft.newPayee!;
    final nick = TextEditingController(text: np.name.split(' ').first);
    String? err;
    bool busy = false;
    final saved = await showAmanaSheet<bool>(context, semanticLabel: tl('Save payee'), builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      return SheetScaffold(
        title: tl('Save this payee'),
        footer: AmanaButton(
          label: tl('Save payee'), loading: busy,
          onPressed: () async {
            set(() { busy = true; err = null; });
            try {
              await ctx.repo.addPayee(NewPayee(name: np.name, nickname: nick.text, bankName: np.bankName, branch: np.branch, accountNumber: np.accountNumber));
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            } on RepositoryException catch (e) {
              set(() { busy = false; err = e.message; });
            }
          },
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${np.name}\n${np.bankName} ${np.accountNumber}', style: ctx.t.body),
          const SizedBox(height: Sp.lg),
          AmanaTextField(label: tl('Nickname'), controller: nick, error: err, helper: tl('How you will find them next time'), maxLength: 24, autofocus: true),
        ]),
      );
    }));
    nick.dispose();
    if (saved == true && mounted) {
      setState(() => _saved = true);
      AmanaToast.show(context, tl('Payee saved'), kind: BannerKind.success);
    }
  }

  Future<void> _share(TransferOutcome x) async {
    final from = context.repo.account(x.draft.fromAccountId).name;
    final text = receiptText(x, fromName: from);
    await showAmanaSheet<void>(context, semanticLabel: tl('Share receipt'), builder: (ctx) => SheetScaffold(
          title: tl('Share receipt'),
          footer: AmanaButton(label: tl('Copy receipt text'), icon: LucideIcons.copy, onPressed: () async { await copyText(ctx, text, done: tl('Receipt copied')); }),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity, padding: const EdgeInsets.all(Sp.md),
              decoration: BoxDecoration(color: ctx.c.surfaceAlt, borderRadius: Rad.rMd, border: Border.all(color: ctx.c.line)),
              child: SelectableText(text, style: ctx.t.mono.copyWith(color: ctx.c.ink, fontSize: 13)),
            ),
            Note(tl('This concept has no system share sheet. Copy the text and paste it into a message.')),
          ]),
        ));
  }

  void _tryAgain(TransferOutcome x) {
    final repo = context.repo;
    final d = PayFlow.redraft(repo, x.draft);
    Navigator.of(context, rootNavigator: true).pushReplacementNamed(Routes.review, arguments: d);
  }

  void _edit(TransferOutcome x) {
    final d = x.draft;
    final nav = Navigator.of(context, rootNavigator: true);
    switch (d.kind) {
      case TransferKind.bill:
        nav.pushReplacementNamed(Routes.bills, arguments: d.billAccountId);
      case TransferKind.qr:
        nav.pushReplacementNamed(Routes.transfer, arguments: TransferArgs(kind: TransferKind.qr, merchant: d.merchant, amountMinor: d.amountMinor));
      case TransferKind.own:
        nav.pushReplacementNamed(Routes.transfer, arguments: TransferArgs(kind: TransferKind.own, toAccountId: d.toAccountId, amountMinor: d.amountMinor));
      default:
        nav.pushReplacementNamed(Routes.transfer, arguments: TransferArgs(payeeId: d.payeeId, amountMinor: d.amountMinor));
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = o;
    if (x == null) {
      return PayPage(title: tl('Result'), showBack: false, slivers: [SliverToBoxAdapter(child: ErrorState(title: tl('We cannot find that payment'), body: tl('It may have been cleared. Check your history before sending again.'), onRetry: _done))]);
    }
    _haptic(x);
    return switch (x.status) {
      OutcomeStatus.success => _success(x),
      OutcomeStatus.failed => _failed(x),
      _ => _unknown(x),
    };
  }

  // ---------------------------------------------------------------- success

  Widget _success(TransferOutcome x) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final d = x.draft;
    final q = x.quote;
    final scheduled = d.scheduleOn != null;
    final ex = PayFlow.extras(d.id);
    final from = repo.account(d.fromAccountId);
    final after = x.balanceAfterMinor ?? from.balanceMinor;
    final before = scheduled ? after : after + d.amountMinor + q.feeMinor;
    final title = scheduled ? tl('Scheduled') : switch (d.kind) { TransferKind.bill || TransferKind.qr => tl('Paid'), TransferKind.own => tl('Moved'), _ => tl('Sent') };
    return PayPage(
      title: title, showBack: false,
      bar: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(label: tl('Done'), onPressed: _done),
        if (x.txnId != null) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: AmanaButton(label: tl('See it in history'), variant: ButtonVariant.quiet, onPressed: () => Routes.toReceipt(context, x.txnId!))),
      ]),
      slivers: [
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.sm),
          child: _Receipt(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 28, height: 28, decoration: BoxDecoration(color: c.profitSoft, shape: BoxShape.circle), child: Icon(LucideIcons.check, size: 16, color: c.profit)),
                const SizedBox(width: Sp.sm),
                Expanded(child: Semantics(liveRegion: true, child: Text(scheduled ? tl('Scheduled. Nothing has moved yet.') : x.message, style: t.label.copyWith(color: c.profit, fontWeight: FontWeight.w600)))),
              ]),
              const SizedBox(height: Sp.lg),
              _Settle(child: MoneyText(d.amountMinor, size: 46, weight: FontWeight.w600, direction: 'debit', hidden: false)),
              const SizedBox(height: 2),
              Text('to ${q.recipientName}', style: t.lead),
              const SizedBox(height: Sp.lg),
              if (!scheduled) ...[
                Text(tl('Balance in {0}', [from.name]), style: t.labelMuted),
                const SizedBox(height: 2),
                _Recount(from: before, to: after),
                const SizedBox(height: Sp.md),
              ],
              FactRow(scheduled ? (ex.recurring ? tl('Repeats') : tl('Goes on')) : tl('Arrives'), scheduled ? (ex.recurring ? tl('Monthly on day {0}', [ex.recurringDay]) : dateShort(d.scheduleOn!)) : arrivalFor(repo.rail(q.railId), repo.today, repo.now.hour * 60 + repo.now.minute).headline, detail: scheduled ? tl('First run {0}', [dateWithHijri(d.scheduleOn!)]) : null),
              FactRow(tl('Rail and fee'), '${q.railName} · ${q.feeMinor == 0 ? 'no fee' : Money.format(q.feeMinor)}'),
              FactRow(tl('From'), from.name, detail: from.maskedNumber),
              if (d.purpose != null) FactRow(tl('Purpose'), d.purpose!),
              FactRow(tl('Reference'), x.reference, mono: true),
              FactRow(tl('When'), '${Dates.format(Ymd.parse(x.at))}, ${Dates.time(x.at)}', detail: '\u2248 ${dateWithHijri(Ymd.parse(x.at)).split('· \u2248 ').last}', divider: false),
            ]),
          ),
        )),
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.lg),
          child: Row(children: [
            Expanded(child: AmanaButton(label: tl('Copy'), icon: LucideIcons.copy, variant: ButtonVariant.secondary, compact: true, onPressed: () => copyText(context, receiptText(x, fromName: from.name), done: tl('Receipt copied')))),
            const SizedBox(width: Sp.md),
            Expanded(child: AmanaButton(label: tl('Share'), icon: LucideIcons.share, variant: ButtonVariant.secondary, compact: true, onPressed: () => _share(x))),
          ]),
        )),
        if (d.newPayee != null && d.payeeId == null && !_saved)
          gutter(Padding(
            padding: const EdgeInsets.only(top: Sp.md),
            child: AmanaButton(label: tl('Save {0} as a payee', [q.recipientName.split(' ').first]), icon: LucideIcons.userPlus, variant: ButtonVariant.secondary, onPressed: () => _savePayee(x)),
          )),
        if (_saved) gutter(Padding(padding: EdgeInsets.only(top: Sp.md), child: AmanaBanner(kind: BannerKind.success, text: tl('Saved to your payees. Next time, find them in Send.')))),
        gutter(const SizedBox(height: Sp.xxl)),
      ],
    );
  }

  // ---------------------------------------------------------------- failed

  Widget _failed(TransferOutcome x) {
    final c = context.c;
    final t = context.t;
    final q = x.quote;
    return PayPage(
      title: tl('Not sent'), showBack: false,
      bar: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(label: tl('Try again'), icon: LucideIcons.refreshCw, onPressed: () => _tryAgain(x)),
        const SizedBox(height: Sp.sm),
        Row(children: [
          Expanded(child: AmanaButton(label: tl('Edit details'), variant: ButtonVariant.secondary, compact: true, onPressed: () => _edit(x))),
          const SizedBox(width: Sp.md),
          Expanded(child: AmanaButton(label: tl('Close'), variant: ButtonVariant.quiet, compact: true, onPressed: _done)),
        ]),
      ]),
      slivers: [
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: c.errorSoft, shape: BoxShape.circle), child: Icon(LucideIcons.circleX, color: c.error, size: 26)),
            const SizedBox(height: Sp.lg),
            Semantics(liveRegion: true, header: true, child: Text(tl('It did not go through.'), style: t.h2)),
            const SizedBox(height: Sp.sm),
            Text(x.message, style: t.body.copyWith(color: c.muted)),
            const SizedBox(height: Sp.lg),
            AmanaBanner(kind: BannerKind.info, title: tl('What to do'), text: tl('Nothing moved, so trying again cannot pay twice. Your details are kept: tap Try again, or change them first.')),
            const SizedBox(height: Sp.lg),
            FactRow(tl('Amount'), Money.format(x.draft.amountMinor)),
            FactRow('To', q.recipientName, detail: q.recipientDetail),
            FactRow(tl('Reference'), x.reference, mono: true, divider: false),
          ]),
        )),
      ],
    );
  }

  // ---------------------------------------------------------------- unknown

  Widget _unknown(TransferOutcome x) {
    final c = context.c;
    final t = context.t;
    final q = x.quote;
    return PayPage(
      title: tl('Not confirmed'), showBack: false,
      bar: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(key: const ValueKey('check-status'), label: _checking ? tl('Asking the receiving bank…') : tl('Check status'), icon: LucideIcons.refreshCw, loading: _checking, onPressed: _check),
        const SizedBox(height: Sp.sm),
        AmanaButton(label: tl('Back to Home'), variant: ButtonVariant.quiet, onPressed: _done),
      ]),
      slivers: [
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: c.warningSoft, shape: BoxShape.circle), child: Icon(LucideIcons.hourglass, color: c.warning, size: 26)),
            const SizedBox(height: Sp.lg),
            Semantics(liveRegion: true, header: true, child: Text(tl('Money has not been confirmed as moved.'), key: const ValueKey('unknown-headline'), style: t.h2)),
            const SizedBox(height: Sp.sm),
            Text(tl('Do not retry yet.'), key: const ValueKey('unknown-donot'), style: t.lead.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: Sp.sm),
            Text(tl('The receiving bank has not answered. Your money is on hold, not lost. It will either arrive or come back, and we will tell you which.'), style: t.body.copyWith(color: c.muted)),
            if (_checkNote != null) Padding(padding: const EdgeInsets.only(top: Sp.lg), child: AmanaBanner(kind: BannerKind.warning, text: '$_checkNote${_checkedAt == null ? '' : ' Last checked $_checkedAt.'}')),
            const SizedBox(height: Sp.lg),
            FactRow(tl('On hold'), Money.format(x.draft.amountMinor), detail: tl('Plus {0} only if it arrives', [q.feeMinor == 0 ? 'no fee' : '${Money.format(q.feeMinor)} fee']), strong: true),
            FactRow('To', q.recipientName, detail: q.recipientDetail),
            FactRow(tl('Rail'), q.railName),
            FactRow(tl('Reference'), x.reference, mono: true, detail: tl('Quote this if you call us.')),
            FactRow(tl('Sent at'), '${Dates.format(Ymd.parse(x.at))}, ${Dates.time(x.at)}', divider: false),
            const SizedBox(height: Sp.lg),
            AmanaBanner(
              kind: BannerKind.info, title: tl('Why you cannot send it again'),
              text: tl('This payment has its own key. If you authorise it again we return this same result instead of sending a second time. Sending a new payment now could pay twice.'),
            ),
            const SizedBox(height: Sp.xxl),
          ]),
        )),
      ],
    );
  }
}

/// The receipt slip. The rosette draws once behind it (receipt place), never behind the text rows' meaning.
class _Receipt extends StatelessWidget {
  const _Receipt({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rLg, border: Border.all(color: c.line)),
      child: ClipRRect(
        borderRadius: Rad.rLg,
        child: Stack(children: [
          Positioned(right: -70, top: -50, child: ExcludeSemantics(child: RosetteDraw(place: RosettePlace.receipt, size: 300, opacity: 0.1, strokeWidth: 1))),
          Padding(padding: const EdgeInsets.all(Sp.lg), child: child),
        ]),
      ),
    );
  }
}

/// The amount settles: a 6 px drop into place (reduced motion: a 120 ms fade).
class _Settle extends StatelessWidget {
  const _Settle({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final reduce = Motion.reduce(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1), duration: reduce ? Motion.reduced : Motion.settle, curve: Motion.ease,
      builder: (context, p, ch) => reduce ? Opacity(opacity: p, child: ch) : Transform.translate(offset: Offset(0, -6 * (1 - p)), child: ch),
      child: child,
    );
  }
}

/// The balance recounts from what it was to what it is now (MoneyText's settle on a real change).
class _Recount extends StatefulWidget {
  const _Recount({required this.from, required this.to});
  final int from, to;
  @override
  State<_Recount> createState() => _RecountState();
}

class _RecountState extends State<_Recount> {
  late int _v = widget.from;
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 260), () { if (mounted) setState(() => _v = widget.to); });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MoneyText(_v, size: 28, settle: true, weight: FontWeight.w600, hidden: false, direction: 'balance');
}
