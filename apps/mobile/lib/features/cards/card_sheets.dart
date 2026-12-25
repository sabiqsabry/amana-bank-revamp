/// Bottom sheets for the Cards room: simulated re-authentication, daily limits, change PIN, report lost.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/dialog.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/sheet.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/card_rules.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/rules.dart';
import '../../l10n/tr.dart';

const demoOtp = '123456';

/// Simulated step-up. Resolves true when the user "authenticates" (fingerprint button or the demo code).
Future<bool> showReauthSheet(BuildContext context, {required String reason}) async {
  final ok = await showAmanaSheet<bool>(context, semanticLabel: tl('Confirm it is you'), builder: (_) => _Reauth(reason: reason));
  return ok == true;
}

class _Reauth extends StatefulWidget {
  const _Reauth({required this.reason});
  final String reason;
  @override
  State<_Reauth> createState() => _ReauthState();
}

class _ReauthState extends State<_Reauth> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _bio() async {
    setState(() { _busy = true; _error = null; });
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Haptics.success();
    Navigator.of(context).pop(true);
  }

  void _submit(String v) {
    if (v.length < 6) { setState(() => _error = null); return; }
    if (v == demoOtp) {
      Haptics.success();
      Navigator.of(context).pop(true);
    } else {
      Haptics.error();
      setState(() => _error = tl('That code is not right. Check the SMS and try again.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return SheetScaffold(
      title: tl('Confirm it is you'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.reason, style: t.body),
        const SizedBox(height: Sp.lg),
        AmanaButton(label: tl('Use fingerprint or face'), icon: LucideIcons.fingerprint, loading: _busy, onPressed: _bio),
        const SizedBox(height: Sp.lg),
        AmanaTextField(
          label: tl('Or the 6-digit code from SMS'), controller: _code, keyboardType: TextInputType.number, maxLength: 6, error: _error, onChanged: _submit,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly], helper: tl('Demo: biometrics are simulated, the code is 123456.'), fieldKey: const ValueKey('reauth-code'),
        ),
        const SizedBox(height: Sp.sm),
      ]),
    );
  }
}

Future<void> showLimitsSheet(BuildContext context, BankCard card) => showAmanaSheet<void>(context, semanticLabel: tl('Daily limits'), builder: (_) => LimitsSheet(card: card));

class LimitsSheet extends StatefulWidget {
  const LimitsSheet({super.key, required this.card});
  final BankCard card;
  @override
  State<LimitsSheet> createState() => _LimitsSheetState();
}

class _LimitsSheetState extends State<LimitsSheet> {
  late final _pos = TextEditingController(text: '${widget.card.limits.posDailyUserMinor ~/ 100}');
  late final _atm = TextEditingController(text: '${widget.card.limits.atmDailyUserMinor ~/ 100}');
  late int? _posMinor = widget.card.limits.posDailyUserMinor, _atmMinor = widget.card.limits.atmDailyUserMinor;
  bool _touched = false, _saving = false;

  @override
  void dispose() {
    _pos.dispose();
    _atm.dispose();
    super.dispose();
  }

  Problem? get _posProblem => CardRules.validateDailyLimit(_posMinor, bankMaxMinor: widget.card.limits.posDailyBankMaxMinor, channel: tl('card spend'));
  Problem? get _atmProblem => CardRules.validateDailyLimit(_atmMinor, bankMaxMinor: widget.card.limits.atmDailyBankMaxMinor, channel: tl('ATM'));

  Future<void> _save() async {
    setState(() => _touched = true);
    if (_posProblem != null || _atmProblem != null) { Haptics.error(); return; }
    setState(() => _saving = true);
    try {
      await context.repo.setCardLimits(widget.card.id, atmDailyMinor: _atmMinor, posDailyMinor: _posMinor);
      Haptics.success();
      if (mounted) Navigator.of(context).pop();
    } on RepositoryException catch (e) {
      Haptics.error();
      if (mounted) { setState(() => _saving = false); AmanaToast.show(context, e.message, kind: BannerKind.error); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.card.limits;
    return SheetScaffold(
      title: tl('Daily limits'),
      footer: AmanaButton(label: tl('Save limits'), loading: _saving, onPressed: _save),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tl('Lower limits protect you if the card is lost. You can never go above the bank maximum.'), style: context.t.body),
        const SizedBox(height: Sp.lg),
        AmountField(
          label: tl('Card spend per day'), controller: _pos, onMinorChanged: (v) => setState(() { _posMinor = v; _touched = true; }),
          error: _touched ? _posProblem?.message : null, helper: tl('Bank maximum {0}', [Money.format(l.posDailyBankMaxMinor)]),
        ),
        const SizedBox(height: Sp.md),
        AmountField(
          label: tl('ATM cash per day'), controller: _atm, onMinorChanged: (v) => setState(() { _atmMinor = v; _touched = true; }),
          error: _touched ? _atmProblem?.message : null, helper: tl('Bank maximum {0}', [Money.format(l.atmDailyBankMaxMinor)]),
        ),
        const SizedBox(height: Sp.sm),
      ]),
    );
  }
}

Future<void> showPinSheet(BuildContext context) => showAmanaSheet<void>(context, semanticLabel: tl('Change PIN'), builder: (_) => const _PinSheet());

class _PinSheet extends StatefulWidget {
  const _PinSheet();
  @override
  State<_PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<_PinSheet> {
  final _cur = TextEditingController(), _new = TextEditingController(), _again = TextEditingController();
  String? _eCur, _eNew, _eAgain;
  bool _saving = false;

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final eCur = RegExp(r'^\d{4}$').hasMatch(_cur.text) ? null : tl('Enter your current four-digit PIN.');
    final eNew = CardRules.validatePin(_new.text, current: _cur.text)?.message;
    final eAgain = _again.text == _new.text ? null : tl('The two new PINs do not match.');
    setState(() { _eCur = eCur; _eNew = eNew; _eAgain = eNew == null ? eAgain : null; });
    if (eCur != null || eNew != null || eAgain != null) { Haptics.error(); return; }
    setState(() => _saving = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    Haptics.success();
    if (!mounted) return;
    Navigator.of(context).pop();
    AmanaToast.show(context, tl('PIN changed (simulated). A real PIN never leaves the bank’s secure system.'), kind: BannerKind.success);
  }

  @override
  Widget build(BuildContext context) {
    final fmt = [FilteringTextInputFormatter.digitsOnly];
    return SheetScaffold(
      title: tl('Change PIN'),
      footer: AmanaButton(label: tl('Change PIN'), loading: _saving, onPressed: _save),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tl('Use four digits you do not use anywhere else. Nothing you type here is stored.'), style: context.t.body),
        const SizedBox(height: Sp.lg),
        AmanaTextField(label: tl('Current PIN'), controller: _cur, obscure: true, keyboardType: TextInputType.number, maxLength: 4, inputFormatters: fmt, error: _eCur, fieldKey: const ValueKey('pin-current')),
        const SizedBox(height: Sp.md),
        AmanaTextField(label: tl('New PIN'), controller: _new, obscure: true, keyboardType: TextInputType.number, maxLength: 4, inputFormatters: fmt, error: _eNew, fieldKey: const ValueKey('pin-new')),
        const SizedBox(height: Sp.md),
        AmanaTextField(label: tl('New PIN again'), controller: _again, obscure: true, keyboardType: TextInputType.number, maxLength: 4, inputFormatters: fmt, error: _eAgain, fieldKey: const ValueKey('pin-again')),
        const SizedBox(height: Sp.sm),
      ]),
    );
  }
}

/// Consequences and replacement steps, then a confirm. Returns true when the card was blocked.
Future<bool> showReportLostSheet(BuildContext context, BankCard card) async {
  final r = await showAmanaSheet<bool>(context, semanticLabel: tl('Report lost or stolen'), builder: (_) => _ReportLost(card: card));
  return r == true;
}

class _ReportLost extends StatefulWidget {
  const _ReportLost({required this.card});
  final BankCard card;
  @override
  State<_ReportLost> createState() => _ReportLostState();
}

class _ReportLostState extends State<_ReportLost> {
  bool _busy = false;

  Future<void> _block() async {
    final sure = await showAmanaDialog(context, title: tl('Block this card for good?'), body: tl('Card ending {0} will stop working everywhere straight away. This cannot be undone.', [widget.card.last4]), confirmLabel: tl('Block card'), cancelLabel: tl('Keep it'), destructive: true);
    if (!sure || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.repo.blockCard(widget.card.id);
      Haptics.success();
      if (mounted) Navigator.of(context).pop(true);
    } on RepositoryException catch (e) {
      Haptics.error();
      if (mounted) { setState(() => _busy = false); AmanaToast.show(context, e.message, kind: BannerKind.error); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    Widget item(IconData i, String s) => Padding(
          padding: const EdgeInsets.only(bottom: Sp.sm),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(i, size: 18, color: c.muted), const SizedBox(width: Sp.md), Expanded(child: Text(s, style: t.body))]),
        );
    return SheetScaffold(
      title: tl('Report lost or stolen'),
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(label: tl('Block card ending {0}', [widget.card.last4]), variant: ButtonVariant.destructive, icon: LucideIcons.ban, loading: _busy, onPressed: _block),
        const SizedBox(height: Sp.xs),
        AmanaButton(label: tl('Not now'), variant: ButtonVariant.quiet, onPressed: () => Navigator.of(context).pop(false)),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tl('If you only cannot find it, freeze it instead. You can unfreeze later.'), style: t.body.copyWith(color: c.muted)),
        const SizedBox(height: Sp.lg),
        Semantics(header: true, child: Text(tl('What happens when you block it'), style: t.bodyStrong)),
        const SizedBox(height: Sp.sm),
        item(LucideIcons.ban, tl('The card stops working at shops, online and at ATMs, straight away, and cannot be turned back on.')),
        item(LucideIcons.clock, tl('Payments already authorised (pending) may still post to your account.')),
        item(LucideIcons.repeat, tl('Anything that charges this card, like a subscription, will fail until you give the new card.')),
        item(LucideIcons.shieldCheck, tl('You are not responsible for charges after you report, when the card was not used by you.')),
        const SizedBox(height: Sp.md),
        Semantics(header: true, child: Text(tl('Getting a replacement'), style: t.bodyStrong)),
        const SizedBox(height: Sp.sm),
        item(LucideIcons.numbers, tl('1. We record the report and keep this card blocked.')),
        item(LucideIcons.mapPin, tl('2. A new card with a new number goes to your branch ({0}). Allow 5 to 7 working days.', [context.repo.account(widget.card.accountId).branch])),
        item(LucideIcons.keyRound, tl('3. Collect it with your ID and set a new PIN at the branch or here.')),
        item(LucideIcons.phone, tl('Questions or need help now? Call {0} (24 hours).', [widget.card.hotline])),
        const SizedBox(height: Sp.sm),
      ]),
    );
  }
}
