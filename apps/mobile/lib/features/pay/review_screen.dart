// Review (fee, rail, arrival, recipient name check, balance after, edit links), then a clear two-step confirm:
// "Continue to authorise" opens the authorise sheet (OTP or biometric simulation, attempts left), whose button
// states exactly what will happen. No hold-to-confirm. The draft id is the idempotency key throughout.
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
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/components/stepper.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/money.dart';
import '../../domain/pay_rules.dart';
import '../../domain/rules.dart';
import 'pay_flow.dart';
import 'pay_widgets.dart';
import 'transfer_screen.dart' show stepLabels;
import '../../l10n/tr.dart';

String actionVerb(TransferKind k) => switch (k) { TransferKind.bill || TransferKind.qr => tl('Pay'), TransferKind.own => tl('Move'), _ => tl('Send') };

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.draft});
  final TransferDraft draft;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  bool _redirected = false;

  TransferDraft get d => widget.draft;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A draft that already has an outcome never goes through authorise twice: show what happened.
    if (!_redirected && context.repo.outcome(d.id) != null) {
      _redirected = true;
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) Routes.toResult(context, d.id); });
    }
  }

  Future<void> _authorise() async {
    final o = await showAmanaSheet<TransferOutcome>(context, dismissible: false, semanticLabel: tl('Authorise'), builder: (ctx) => AuthoriseSheet(draft: d));
    if (o != null && mounted) Routes.toResult(context, o.id);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final q = repo.quote(d);
    final ex = PayFlow.extras(d.id);
    final from = repo.account(d.fromAccountId);
    final rail = repo.rail(q.railId);
    final now = repo.now;
    final arrival = d.scheduleOn != null ? null : arrivalFor(rail, repo.today, now.hour * 60 + now.minute);
    final pop = Navigator.of(context).maybePop;
    final isScheduled = d.scheduleOn != null;

    final nameCheck = switch (d.kind) {
      TransferKind.own => (tl('Your own account'), tl('Held in your name, so no name check is needed.')),
      TransferKind.qr => (tl('Merchant name from the QR'), tl('Check it is the shop in front of you. The code supplied this name; the bank has not verified it.')),
      TransferKind.bill => (tl('Biller'), tl('Paid to the biller\'s reference shown below. The biller applies it to the account.')),
      _ => d.payeeId != null
          ? (tl('Matches the bank\'s record'), tl('The receiving bank gave this name for the account.'))
          : (tl('Checked just now'), tl('Name found at the receiving bank when you added the account. If it is not who you mean, go back.')),
    };

    return PayPage(
      title: tl('Review'),
      bar: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(label: tl('Continue to authorise'), icon: LucideIcons.shieldCheck, onPressed: q.ok ? _authorise : null),
        Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(q.ok ? tl('Nothing is sent yet. Next you confirm with a code.') : tl('Fix the points above to continue. Nothing has been sent.'), style: t.caption, textAlign: TextAlign.center)),
      ]),
      slivers: [
        gutter(Padding(padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.lg), child: StepperBar(current: 2, labels: stepLabels))),
        if (!q.ok)
          gutter(Padding(padding: const EdgeInsets.only(bottom: Sp.lg), child: Column(children: [for (final p in q.problems) Padding(padding: const EdgeInsets.only(bottom: Sp.sm), child: AmanaBanner(kind: BannerKind.error, text: p.message, actionLabel: tl('Edit'), onAction: pop))]))),
        if (repo.sim.offline) gutter(Padding(padding: const EdgeInsets.only(bottom: Sp.lg), child: AmanaBanner(kind: BannerKind.offline, text: tl('You are offline. You can check the details, but sending is paused.')))),
        gutter(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isScheduled ? tl('You are scheduling') : tl('You are {0}', [d.kind == TransferKind.bill || d.kind == TransferKind.qr ? 'paying' : 'sending']), style: t.labelMuted),
          const SizedBox(height: Sp.xs),
          MoneyText(d.amountMinor, size: 48, weight: FontWeight.w600, direction: 'debit', hidden: false),
          const SizedBox(height: Sp.xs),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text('to ${q.recipientName}', style: t.lead, maxLines: 3, overflow: TextOverflow.ellipsis)),
            TextAction(tl('Edit'), onTap: () => pop(), semanticLabel: tl('Edit amount or recipient')),
          ]),
        ])),
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.lg),
          child: Column(children: [
            FactRow(tl('Recipient'), q.recipientName, detail: q.recipientDetail, strong: true),
            FactRow(tl('Name check'), nameCheck.$1, detail: nameCheck.$2, trailing: Icon(d.kind == TransferKind.qr ? LucideIcons.triangleAlert : LucideIcons.badgeCheck, size: 18, color: d.kind == TransferKind.qr ? c.warning : c.profit)),
            FactRow(tl('Rail'), q.railName, trailing: d.kind == TransferKind.otherBank ? TextAction(tl('Change'), onTap: () => pop(), semanticLabel: tl('Change rail')) : null),
            FactRow(tl('Fee'), q.feeMinor == 0 ? tl('No fee') : Money.format(q.feeMinor), detail: q.feeMinor == 0 ? null : tl('Total taken {0}', [Money.format(q.totalMinor)])),
            if (arrival != null) FactRow(tl('Arrives'), arrival.headline, detail: arrival.detail) else FactRow(ex.recurring ? tl('Repeats') : tl('Goes on'), ex.recurring ? tl('Monthly on day {0}', [ex.recurringDay]) : dateWithHijri(d.scheduleOn!), detail: ex.recurring ? tl('First run {0}. Funds and limits are checked each time.', [dateWithHijri(d.scheduleOn!)]) : tl('Nothing moves today. Funds and limits are checked that day.')),
            FactRow(tl('From'), from.name, detail: tl('{0} · {1} free to spend', [from.maskedNumber, Money.format(from.freeToSpendMinor)]), trailing: TextAction(tl('Edit'), onTap: () => pop(), semanticLabel: tl('Change account'))),
            FactRow(isScheduled ? tl('Balance now') : tl('Balance after'), Money.format(isScheduled ? from.balanceMinor : q.balanceAfterMinor), detail: isScheduled ? tl('Unchanged until it runs.') : tl('{0} of it free to spend. Pots and holds stay set aside.', [Money.format(from.freeToSpendMinor - q.totalMinor)]), valueColor: !isScheduled && q.balanceAfterMinor < 0 ? c.error : null),
            if (d.purpose != null) FactRow(tl('Purpose'), d.purpose!),
            if (d.note != null) FactRow(tl('Reference'), d.note!),
            FactRow(tl('Limit left today'), Money.format(q.limitRemainingMinor), detail: tl('On {0} payments', [limitKeyFor(d.kind).name == 'ownAccount' ? 'own-account' : limitKeyFor(d.kind).name]), divider: false),
          ]),
        ), bottom: Sp.lg),
        gutter(Disclosure(isScheduled ? tl('Demo values for fees and cut-offs. A scheduled payment can be paused or cancelled in Scheduled.') : tl('Demo values for fees, limits and arrival times. Money here is not real.'), padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.xxl))),
      ],
    );
  }
}

/// OTP / biometric step. Pops with the [TransferOutcome]. Attempts are counted per draft.
class AuthoriseSheet extends StatefulWidget {
  const AuthoriseSheet({super.key, required this.draft});
  final TransferDraft draft;
  @override
  State<AuthoriseSheet> createState() => _AuthoriseSheetState();
}

class _AuthoriseSheetState extends State<AuthoriseSheet> {
  final _otp = TextEditingController();
  bool _busy = false, _bio = false;
  String? _error;

  TransferDraft get d => widget.draft;
  int get _left => PayFlow.attemptsLeft(d.id);

  @override
  void dispose() {
    _otp.dispose();
    super.dispose();
  }

  Future<void> _go(String code) async {
    if (_busy) return; // one request per draft at a time
    setState(() { _busy = true; _error = null; });
    final repo = context.repo;
    try {
      final o = await PayFlow.authorise(repo, d, code);
      if (!mounted) return;
      if (o.status == OutcomeStatus.success) {
        Haptics.success();
      } else {
        Haptics.error();
      }
      Navigator.of(context).pop(o);
    } on RepositoryException catch (e) {
      if (!mounted) return;
      Haptics.error();
      if (e.code == 'invalid_otp') PayFlow.wrongCode(d.id);
      _otp.clear();
      setState(() {
        _busy = false;
        _bio = false;
        _error = e.code == 'invalid_otp' ? (_left > 0 ? (_left == 1 ? tl('That code is not right. 1 attempt left. Nothing was sent.') : tl('That code is not right. {0} attempts left. Nothing was sent.', [_left])) : null) : e.message;
      });
      announce(context, _error ?? tl('Authorisation locked for this payment.'));
    }
  }

  Future<void> _biometric() async {
    setState(() { _bio = true; _error = null; });
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    await _go('123456');
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final q = repo.quote(d);
    final locked = _left <= 0;
    final ex = PayFlow.extras(d.id);
    final verb = d.scheduleOn != null ? (ex.recurring ? tl('Schedule every month') : tl('Schedule it')) : '${actionVerb(d.kind)} ${Money.format(d.amountMinor)}';
    return PopScope(
      canPop: !_busy,
      child: SheetScaffold(
        title: tl('Authorise'),
        padding: const EdgeInsets.fromLTRB(Sp.gutter, 0, Sp.gutter, Sp.md),
        footer: locked
            ? AmanaButton(label: tl('Close'), variant: ButtonVariant.secondary, onPressed: () => Navigator.of(context).maybePop())
            : AmanaButton(key: const ValueKey('authorise-go'), label: verb, loading: _busy && !_bio, onPressed: _busy || _otp.text.length < 6 ? null : () => _go(_otp.text)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${Money.format(d.amountMinor)}${q.feeMinor > 0 ? ' + ${Money.format(q.feeMinor)} fee' : ''} to ${q.recipientName}', style: t.lead),
          const SizedBox(height: Sp.xs),
          Text(d.scheduleOn != null ? tl('Nothing moves until {0}.', [dateShort(d.scheduleOn!)]) : tl('This moves money. It cannot be taken back from here.'), style: t.labelMuted),
          const SizedBox(height: Sp.lg),
          if (locked)
            AmanaBanner(kind: BannerKind.error, title: tl('Paused for this payment'), text: tl('Too many wrong codes. Nothing was sent. Close this, then start the payment again to get a fresh code.'))
          else ...[
            AmanaTextField(
              label: tl('Code from the SMS'), hint: tl('6 digits'), controller: _otp, keyboardType: TextInputType.number, maxLength: 6, enabled: !_busy, autofocus: true, fieldKey: const ValueKey('otp-field'),
              textStyle: t.money(24, w: FontWeight.w600), error: _error, autofillHints: const [AutofillHints.oneTimeCode],
              helper: tl('Demo code: 123456 · {0} of {1} attempts left', [_left, PayFlow.maxOtpAttempts]),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Sp.md),
            AmanaButton(key: const ValueKey('biometric'), label: _bio ? tl('Checking…') : tl('Use fingerprint or face'), icon: LucideIcons.scanFace, variant: ButtonVariant.secondary, loading: _bio, onPressed: _busy ? null : _biometric),
            const SizedBox(height: Sp.sm),
            Text(tl('The fingerprint check is simulated and uses the same one-time code.'), style: t.caption),
          ],
        ]),
      ),
    );
  }
}

/// Debug-only: opens the authorise sheet for screenshots.
Future<void> showAuthoriseDemo(BuildContext context, TransferDraft d) => showAmanaSheet<TransferOutcome>(context, dismissible: false, builder: (ctx) => AuthoriseSheet(draft: d));
