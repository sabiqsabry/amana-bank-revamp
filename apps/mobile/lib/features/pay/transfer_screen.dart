// Send money / Own accounts / Scan-to-pay amount. Step 1: who. Step 2: how much (own pad, funds check, rail, purpose, when).
// Builds a TransferDraft and goes to Review. Own-account moves into and out of pots finish here (no rail involved).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/dialog.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/list_row.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/components/stepper.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/pay_rules.dart';
import '../../domain/rules.dart';
import 'amount_step.dart';
import 'pay_flow.dart';
import 'pay_widgets.dart';
import '../../l10n/tr.dart';

List<String> get stepLabels => [tl('Who'), tl('How much'), tl('Review'), tl('Authorise')];

/// Generic branch list for the demo (no real branch data is used).
const demoBranches = ['Head Office', 'Colombo Fort', 'Pettah', 'Bambalapitiya', 'Wellawatte', 'Dehiwala', 'Nugegoda', 'Maharagama', 'Negombo', 'Kandy', 'Galle', 'Matara', 'Kurunegala', 'Jaffna'];

enum _OwnMode { accounts, toPot, fromPot }

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key, this.args});
  final TransferArgs? args;

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  late TransferKind _kind;
  late String _draftId;
  int _step = 0;
  late int _startStep;

  Payee? _payee;
  NewPayee? _newPayee;
  Merchant? _merchant;
  Account? _from, _to;
  Pot? _pot;
  _OwnMode _own = _OwnMode.accounts;

  String _amount = '';
  String? _rail, _purpose;
  When _when = When.now;
  Ymd? _date;
  int _day = 1;
  final _note = TextEditingController();
  bool _init = false;

  // recipient step
  final _search = TextEditingController();
  bool _newOpen = false;
  String? _bank, _branch, _verifiedName, _acctError, _verifyError;
  final _acct = TextEditingController();
  bool _verifying = false;

  // pot move
  bool _moving = false;
  ({Pot pot, bool into, int amount, int freeAfter, String accountName})? _potDone;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final repo = context.repo;
    final a = widget.args ?? const TransferArgs();
    _kind = a.kind;
    _draftId = PayFlow.newDraftId(repo);
    final spendable = repo.accounts.where((x) => !x.isTerm).toList();
    _from = spendable.isEmpty ? repo.accounts.first : spendable.first;
    if (a.payeeId != null) {
      _payee = repo.payee(a.payeeId!);
      _kind = _payee!.isAmana ? TransferKind.amana : TransferKind.otherBank;
    }
    if (a.toAccountId != null) _to = repo.account(a.toAccountId!);
    if (a.merchant != null) {
      _merchant = a.merchant;
      _kind = TransferKind.qr;
    }
    if (a.amountMinor != null && a.amountMinor! > 0) {
      final (m, c) = Money.parts(a.amountMinor!);
      _amount = c == '00' ? m.replaceAll(',', '') : '${m.replaceAll(',', '')}.$c';
    }
    _date = repo.today.addDays(1);
    _day = repo.today.d.clamp(1, 28);
    _startStep = _hasRecipient ? 1 : 0;
    _step = _startStep;
  }

  @override
  void dispose() {
    _note.dispose();
    _search.dispose();
    _acct.dispose();
    super.dispose();
  }

  bool get _hasRecipient => switch (_kind) {
        TransferKind.qr => _merchant != null,
        TransferKind.own => _to != null,
        _ => _payee != null || _newPayee != null,
      };

  int? get _minor => Money.parse(_amount);

  // ---------------------------------------------------------------- draft

  TransferDraft _draft() => TransferDraft(
        id: _draftId, kind: _kind, fromAccountId: _from!.id, amountMinor: _minor ?? 0, toAccountId: _kind == TransferKind.own ? _to?.id : null, payeeId: _payee?.id, newPayee: _payee == null ? _newPayee : null,
        merchant: _merchant, preferredRail: _kind == TransferKind.otherBank ? _railId : null, purpose: _purpose, note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        scheduleOn: switch (_when) { When.now => null, When.later => _date, When.monthly => nextMonthlyRun(context.repo.today, _day) },
      );

  List<RailOption> _options() => railOptions(context.repo.rails, _minor ?? 0, context.repo.limit(LimitKey.otherBank));

  String get _railId {
    final o = _options();
    final chosen = _rail;
    if (chosen != null && o.any((x) => x.rail.id == chosen && x.eligible)) return chosen;
    return suggestRail(o);
  }

  TransferQuote get _quote => context.repo.quote(_draft());

  // ---------------------------------------------------------------- actions

  void _key(String k) {
    setState(() => _amount = k == 'clear' ? '' : applyPadKey(_amount, k));
  }

  Future<void> _review() async {
    final d = _draft();
    PayFlow.setExtras(d.id, PayExtras(recurringDay: _when == When.monthly ? _day : null, editArgs: TransferArgs(kind: _kind, payeeId: _payee?.id, merchant: _merchant, amountMinor: _minor)));
    if (_kind == TransferKind.own && _own != _OwnMode.accounts) return _confirmPot();
    Haptics.light();
    await Routes.toReview(context, d);
    if (mounted) setState(() {});
  }

  Future<void> _confirmPot() async {
    final pot = _pot!;
    final into = _own == _OwnMode.toPot;
    final amount = _minor!;
    final ok = await showAmanaDialog(
      context,
      title: into ? tl('Set aside {0}?', [Money.format(amount)]) : tl('Release {0}?', [Money.format(amount)]),
      body: into
          ? tl('It stays in {0} but moves out of free-to-spend into "{1}". Nothing leaves your account.', [_from!.name, pot.name])
          : tl('It goes back to free-to-spend in {0}. "{1}" will hold {2}.', [context.repo.account(pot.accountId).name, pot.name, Money.format(pot.balanceMinor - amount)]),
      confirmLabel: into ? tl('Set aside') : tl('Release'),
      cancelLabel: tl('Go back'),
    );
    if (!ok || !mounted) return;
    final repo = context.repo;
    setState(() => _moving = true);
    try {
      final p = into ? await repo.contributeToPot(pot.id, amount, note: tl('Moved in the app')) : await repo.withdrawFromPot(pot.id, amount, note: tl('Moved in the app'));
      final acc = repo.account(p.accountId);
      Haptics.success();
      if (mounted) setState(() { _potDone = (pot: p, into: into, amount: amount, freeAfter: acc.freeToSpendMinor, accountName: acc.name); _moving = false; });
    } on RepositoryException catch (e) {
      Haptics.error();
      if (mounted) {
        setState(() => _moving = false);
        AmanaToast.show(context, tl('{0} Nothing moved.', [e.message]), kind: BannerKind.error);
      }
    }
  }

  Future<void> _verify() async {
    final digits = _acct.text.replaceAll(RegExp(r'\s'), '');
    String? err;
    if (_bank == null) err = tl('Choose the bank first.');
    if (RegExp(r'\D').hasMatch(digits)) {
      setState(() => _acctError = tl('Digits only. Remove spaces, dashes or letters.'));
      return;
    }
    setState(() { _acctError = digits.length < 8 ? tl('Account numbers have at least 8 digits.') : null; _verifyError = err; });
    if (_acctError != null || err != null) return;
    setState(() { _verifying = true; _verifiedName = null; });
    try {
      final name = await context.repo.lookupAccountName(bankName: _bank!, accountNumber: digits);
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _verifiedName = name;
        _verifyError = name == null ? tl('We could not find that account at {0}. Check the number and bank. Nothing was sent.', [_bank]) : null;
      });
      if (name != null) announce(context, tl('Account holder found: {0}', [name]));
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _verifying = false; _verifyError = e.message; });
    }
  }

  void _useNew() {
    final digits = _acct.text.replaceAll(RegExp(r'\s'), '');
    setState(() {
      _newPayee = NewPayee(name: _verifiedName!, nickname: '', bankName: _bank!, branch: _branch ?? 'Head Office', accountNumber: digits);
      _payee = null;
      _kind = _bank == 'Amãna Bank' ? TransferKind.amana : TransferKind.otherBank;
      _when = When.now;
      _step = 1;
    });
  }

  void _pickPayee(Payee p) {
    Haptics.tick();
    setState(() {
      _payee = p;
      _newPayee = null;
      _kind = p.isAmana ? TransferKind.amana : TransferKind.otherBank;
      _step = 1;
    });
  }

  bool _back() {
    if (_step == 1 && _startStep == 0) {
      setState(() { _step = 0; _potDone = null; });
      return false;
    }
    return true;
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final title = switch (_kind) { TransferKind.own => tl('Own accounts'), TransferKind.qr => tl('Scan to pay'), _ => tl('Send money') };
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) => PopScope(
        canPop: !(_step == 1 && _startStep == 0) || _potDone != null,
        onPopInvokedWithResult: (didPop, _) { if (!didPop) _back(); },
        child: _potDone != null ? _potDoneView(title) : (_step == 0 ? _stepWho(title) : _stepAmount(title)),
      ),
    );
  }

  Widget _stepper(int current) => Padding(padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.lg), child: StepperBar(current: current, labels: stepLabels));

  Widget _backLeading() => Tappable(
        onTap: () { if (_back()) Navigator.of(context).maybePop(); }, semanticLabel: tl('Back'), radius: Rad.pill, minSize: 48, excludeSemantics: true,
        child: SizedBox(width: 48, height: 48, child: Icon(LucideIcons.chevronLeft, size: 24, color: context.c.ink)),
      );

  // ---------------------------------------------------------------- step 0

  Widget _stepWho(String title) {
    return _kind == TransferKind.own ? _ownWho(title) : _sendWho(title);
  }

  Widget _sendWho(String title) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final q = _search.text.trim().toLowerCase();
    final payees = repo.payees.where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.nickname.toLowerCase().contains(q) || p.accountNumber.contains(q) || p.bankName.toLowerCase().contains(q)).toList();
    final recentIds = <String>[];
    for (final tx in repo.recentTransactions(limit: 120)) {
      final id = tx.meta.payeeId;
      if (id != null && !recentIds.contains(id) && repo.payees.any((p) => p.id == id)) recentIds.add(id);
      if (recentIds.length == 4) break;
    }
    return PayPage(
      title: title, leading: _backLeading(),
      slivers: [
        gutter(_stepper(0)),
        gutter(AmanaTextField(
          label: tl('Find a payee'), hint: tl('Name, nickname or account number'), controller: _search, onChanged: (_) => setState(() {}), textInputAction: TextInputAction.search,
          prefix: Icon(LucideIcons.search, size: 18, color: c.muted),
        )),
        if (q.isEmpty && recentIds.isNotEmpty) ...[
          gutter(SectionHeader(tl('Recent'), padding: const EdgeInsets.fromLTRB(0, Sp.xl, 0, Sp.sm))),
          gutter(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final id in recentIds)
              Expanded(
                child: Tappable(
                  onTap: () => _pickPayee(repo.payee(id)), semanticLabel: tl('Recent: {0}', [repo.payee(id).displayName]), excludeSemantics: true, radius: Rad.md, minSize: 72,
                  child: SizedBox(width: double.infinity, child: Column(children: [
                    Monogram(repo.payee(id).name, size: 48),
                    const SizedBox(height: Sp.xs),
                    Text(repo.payee(id).displayName, style: t.caption.copyWith(color: c.ink), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                  ])),
                ),
              ),
            for (var i = recentIds.length; i < 4; i++) const Expanded(child: SizedBox()),
          ])),
        ],
        gutter(SectionHeader(q.isEmpty ? tl('Your payees') : tl('Matches'), padding: const EdgeInsets.fromLTRB(0, Sp.xl, 0, Sp.xs), action: tl('Manage'), onAction: () => Routes.toPayees(context))),
        if (payees.isEmpty)
          gutter(EmptyState(compact: true, title: q.isEmpty ? tl('No payees yet') : tl('No payee matches'), body: q.isEmpty ? tl('Add the person or business you pay. We check the account holder\'s name before you send.') : tl('Try a different name, or add "{0}" as a new recipient below.', [_search.text.trim()]), icon: LucideIcons.users))
        else
          GroupSliver(sliver: SliverList.builder(
            itemCount: payees.length,
            itemBuilder: (ctx, i) {
              final p = payees[i];
              return ListRow(
                  title: p.displayName, subtitle: '${p.name} · ${p.bankName} ${p.maskedAccount}', leading: Monogram(p.name, size: 44), divider: i < payees.length - 1, onTap: () => _pickPayee(p),
                  semanticLabel: tl('{0}, {1}, {2}, account ending {3}{4}', [p.displayName, p.name, p.bankName, p.accountNumber.substring(p.accountNumber.length - 4), p.favourite ? ', favourite' : '']),
                  trailing: p.favourite ? Icon(LucideIcons.star, size: 16, color: c.muted, semanticLabel: tl('Favourite')) : null, chevron: true,
                );
            },
          )),
        gutter(_newRecipient(), top: Sp.xl, bottom: Sp.xxxl),
      ],
    );
  }

  Widget _newRecipient() {
    final c = context.c;
    final t = context.t;
    if (!_newOpen) {
      return AmanaButton(label: tl('New recipient'), icon: LucideIcons.userPlus, variant: ButtonVariant.secondary, onPressed: () => setState(() => _newOpen = true));
    }
    return Container(
      padding: const EdgeInsets.only(top: Sp.lg),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Semantics(header: true, child: Text(tl('New recipient'), style: t.h3))),
          TextAction(tl('Close'), onTap: () => setState(() => _newOpen = false)),
        ]),
        const SizedBox(height: Sp.md),
        PickerField(
          label: tl('Bank'), value: _bank, placeholder: tl('Choose a bank'),
          onTap: () async {
            final v = await pickFromList(context, title: tl('Bank'), items: context.repo.banks, selected: _bank, searchLabel: tl('Search banks'));
            if (v != null) setState(() { _bank = v; _verifiedName = null; _verifyError = null; });
          },
        ),
        const SizedBox(height: Sp.md),
        PickerField(
          label: tl('Branch'), value: _branch, placeholder: tl('Choose a branch'),
          onTap: () async {
            final v = await pickFromList(context, title: tl('Branch'), items: demoBranches, selected: _branch, searchLabel: tl('Search branches'));
            if (v != null) setState(() => _branch = v);
          },
        ),
        Note(tl('Branch names are a demo list.')),
        const SizedBox(height: Sp.md),
        AmanaTextField(
          label: tl('Account number'), hint: tl('Paste or type the digits'), controller: _acct, keyboardType: TextInputType.number, error: _acctError, fieldKey: const ValueKey('new-acct'),
          onChanged: (_) => setState(() { _verifiedName = null; _verifyError = null; _acctError = null; }),
          suffix: Tappable(
            onTap: () async {
              final d = await readClipboardText();
              if (d != null) setState(() { _acct.text = d.replaceAll(RegExp(r'[\s-]'), ''); _verifiedName = null; _verifyError = null; });
            },
            semanticLabel: tl('Paste account number'), radius: Rad.pill, minSize: 44, excludeSemantics: true, child: SizedBox(width: 44, height: 44, child: Icon(LucideIcons.clipboardPaste, size: 20, color: c.primary)),
          ),
        ),
        const SizedBox(height: Sp.md),
        if (_verifiedName == null)
          AmanaButton(label: tl('Check the account holder'), icon: LucideIcons.badgeCheck, loading: _verifying, onPressed: _verify, variant: ButtonVariant.secondary),
        if (_verifyError != null) Padding(padding: const EdgeInsets.only(top: Sp.md), child: AmanaBanner(kind: BannerKind.error, text: _verifyError!)),
        if (_verifiedName != null) ...[
          AmanaBanner(kind: BannerKind.success, title: tl('Account holder'), text: tl('{0}\n{1} {2}. If this is not who you mean, do not send.', [_verifiedName, _bank!, _acct.text.trim()])),
          SizedBox(height: Sp.md),
          AmanaButton(label: tl('Use this recipient'), onPressed: _useNew),
        ],
      ]),
    );
  }

  // ---------------------------------------------------------------- step 0 (own)

  Widget _ownWho(String title) {
    final repo = context.repo;
    final spendable = repo.accounts.where((x) => !x.isTerm).toList();
    final others = repo.accounts.where((x) => x.id != _from!.id).toList();
    final pots = repo.pots;
    Widget body;
    switch (_own) {
      case _OwnMode.accounts:
        body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PickerField(label: tl('From'), value: '${_from!.name} · ${_from!.maskedNumber}', onTap: () async {
            final a = await pickAccount(context, accounts: spendable, selectedId: _from!.id, title: tl('Move from'));
            if (a != null) setState(() { _from = a; if (_to?.id == a.id) _to = null; });
          }),
          Padding(padding: EdgeInsets.only(top: Sp.xs, bottom: Sp.md), child: Text(tl('{0} free to spend', [Money.format(_from!.freeToSpendMinor)]), style: context.t.labelMuted)),
          PickerField(label: 'To', value: _to == null ? null : '${_to!.name} · ${_to!.maskedNumber}', placeholder: tl('Choose an account'), onTap: () async {
            final a = await pickAccount(context, accounts: others, selectedId: _to?.id, title: tl('Move to'));
            if (a != null) setState(() => _to = a);
          }),
          Note(tl('Between your own accounts: instant, no fee.')),
        ]);
      case _OwnMode.toPot:
      case _OwnMode.fromPot:
        final into = _own == _OwnMode.toPot;
        body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(into ? tl('Which pot should it go into?') : tl('Which pot should it come out of?'), style: context.t.label),
          if (pots.isEmpty)
            EmptyState(compact: true, title: tl('No pots yet'), body: tl('Pots set money aside inside an account for Hajj, Eid or anything else. Create one in Plan.'), icon: LucideIcons.piggyBank, actionLabel: tl('Open Plan'), onAction: () => Routes.toPots(context))
          else
            for (final (i, p) in pots.indexed)
              choiceRow(
                context, title: p.name, last: i == pots.length - 1, selected: _pot?.id == p.id,
                subtitle: tl('{0} in the pot · held in {1}', [Money.format(p.balanceMinor), repo.account(p.accountId).name]),
                leading: Monogram(p.name, icon: LucideIcons.piggyBank, size: 40), onTap: () => setState(() { _pot = p; _from = repo.account(p.accountId); }),
              ),
          Note(into ? tl('The money stays in the account. It is set aside so it is not free to spend.') : tl('Releasing puts the money back to free-to-spend in the same account.')),
        ]);
    }
    final ready = switch (_own) { _OwnMode.accounts => _to != null, _ => _pot != null };
    return PayPage(
      title: title, leading: _backLeading(),
      bar: AmanaButton(label: tl('Continue'), onPressed: ready ? () => setState(() => _step = 1) : null),
      slivers: [
        gutter(_stepper(0)),
        gutter(Segmented<_OwnMode>(
          value: _own, onChanged: (v) => setState(() { _own = v; _pot = null; if (v == _OwnMode.accounts && _from == null) _from = spendable.first; }),
          items: [SegmentItem(_OwnMode.accounts, tl('Accounts')), SegmentItem(_OwnMode.toPot, tl('Into a pot')), SegmentItem(_OwnMode.fromPot, tl('Out of a pot'))],
        )),
        gutter(Padding(padding: const EdgeInsets.only(top: Sp.xl), child: body), bottom: Sp.xxxl),
      ],
    );
  }

  // ---------------------------------------------------------------- step 1

  String _checkLine(TransferQuote q) {
    if (_kind == TransferKind.own && _own == _OwnMode.fromPot) {
      final left = _pot!.balanceMinor - (_minor ?? 0);
      if ((_minor ?? 0) > _pot!.balanceMinor) return tl('The pot holds {0}. That is {1} more than it has.', [Money.format(_pot!.balanceMinor), Money.format(-left)]);
      return tl('In the pot: {0}{1}', [Money.format(_pot!.balanceMinor), _minor == null || _minor == 0 ? '' : ' · after: ${Money.format(left)}']);
    }
    if (_kind == TransferKind.own && _own == _OwnMode.toPot) {
      if ((_minor ?? 0) > _from!.freeToSpendMinor) return tl('Free to spend is {0}. That is {1} more than you can set aside.', [Money.format(_from!.freeToSpendMinor), Money.format(_minor! - _from!.freeToSpendMinor)]);
      return tl('Free to spend: {0}{1}', [Money.format(_from!.freeToSpendMinor), _minor == null || _minor == 0 ? '' : ' · after: ${Money.format(_from!.freeToSpendMinor - _minor!)}']);
    }
    final real = q.problems.where((p) => p.code != 'amount_required' && p.code != 'recipient_required').toList();
    if (real.isNotEmpty && (_minor ?? 0) > 0) return real.first.message;
    final fee = q.feeMinor;
    if ((_minor ?? 0) == 0) return tl('Free to spend: {0} in {1}', [Money.format(_from!.freeToSpendMinor), _from!.name]);
    final after = _from!.freeToSpendMinor - q.amountMinor - fee;
    return 'After this${fee > 0 ? ' and the ${Money.format(fee)} fee' : ''}: ${Money.format(after)} free to spend'
        '${_when == When.now ? '' : '. We check funds again on the day.'}';
  }

  bool _problem(TransferQuote q) {
    if ((_minor ?? 0) == 0) return false;
    if (_kind == TransferKind.own && _own == _OwnMode.fromPot) return _minor! > _pot!.balanceMinor;
    if (_kind == TransferKind.own && _own == _OwnMode.toPot) return _minor! > _from!.freeToSpendMinor;
    return q.problems.any((p) => p.code != 'amount_required' && p.code != 'recipient_required' && !(_when != When.now && p.code == 'insufficient'));
  }

  bool _ready(TransferQuote q) {
    final m = _minor ?? 0;
    if (m <= 0) return false;
    if (_kind == TransferKind.own && _own != _OwnMode.accounts) return !_problem(q) && !_moving;
    if (_when != When.now) return q.problems.every((p) => p.code == 'insufficient');
    return q.ok;
  }

  Widget _stepAmount(String title) {
    final repo = context.repo;
    final c = context.c;
    final spendable = repo.accounts.where((x) => !x.isTerm).toList();
    final q = _quote;
    final problem = _problem(q);
    final isOwnPot = _kind == TransferKind.own && _own != _OwnMode.accounts;
    final ready = _ready(q);
    final options = _kind == TransferKind.otherBank ? _options() : const <RailOption>[];
    final now = repo.now;
    final nowMin = now.hour * 60 + now.minute;

    final (name, detail) = switch (_kind) {
      TransferKind.qr => (_merchant!.name, tl('{0} · LANKAQR', [_merchant!.city])),
      TransferKind.own when isOwnPot => (_pot!.name, _own == _OwnMode.toPot ? tl('Pot in {0}', [_from!.name]) : tl('Out of the pot into {0}', [_from!.name])),
      TransferKind.own => (_to!.name, tl('{0} · own account', [_to!.maskedNumber])),
      _ => (_payee?.name ?? _newPayee!.name, _payee != null ? '${_payee!.displayName == _payee!.name ? '' : '${_payee!.displayName} · '}${_payee!.bankName} ${_payee!.maskedAccount}' : tl('{0} {1} · not saved yet', [_newPayee!.bankName, _newPayee!.accountNumber])),
    };

    final summary = StringBuffer();
    if (ready && !isOwnPot) {
      summary.write('${q.railName} · ${q.feeMinor == 0 ? 'no fee' : 'fee ${Money.format(q.feeMinor)}'}');
      summary.write(' · ${_when == When.now ? arrivalFor(repo.rail(q.railId), repo.today, nowMin).headline : (_when == When.later ? dateShort(_date!) : 'monthly')}');
    }

    return PayPage(
      title: title, leading: _backLeading(),
      bar: Column(mainAxisSize: MainAxisSize.min, children: [
        if (summary.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: Sp.sm), child: Text(summary.toString(), style: context.t.label.copyWith(color: c.muted), textAlign: TextAlign.center)),
        AmanaButton(label: isOwnPot ? (_own == _OwnMode.toPot ? tl('Set aside') : tl('Release')) : tl('Review'), icon: isOwnPot ? null : LucideIcons.arrowRight, loading: _moving, onPressed: ready ? _review : null),
      ]),
      slivers: [
        if (repo.sim.offline) gutter(AmanaBanner(kind: BannerKind.offline, text: tl('You are offline. You can review, but nothing can be sent. What you entered is kept.')), bottom: Sp.md),
        gutter(_stepper(1)),
        gutter(RecipientStrip(
          name: name, detail: detail, icon: isOwnPot ? LucideIcons.piggyBank : (_kind == TransferKind.qr ? LucideIcons.store : null),
          onChange: _kind == TransferKind.qr ? null : () => setState(() { _step = 0; if (_startStep == 1) { _startStep = 0; } }),
        )),
        gutter(AmountEntry(text: _amount, onKey: _key, checkLine: _checkLine(q), problem: problem), top: Sp.md),
        if (!isOwnPot) ...[
          gutter(Block(tl('Pay from'), top: Sp.lg, child: FromRow(account: _from!, label: tl('Account'), onTap: () async {
            final a = await pickAccount(context, accounts: spendable, selectedId: _from!.id);
            if (a != null) setState(() => _from = a);
          }))),
          if (_kind == TransferKind.otherBank)
            gutter(Block(tl('How it travels'), child: Column(children: [
              for (final (i, o) in options.indexed)
                RailRow(option: o, arrival: arrivalFor(o.rail, repo.today, nowMin), selected: o.rail.id == _railId, last: i == options.length - 1, onTap: () => setState(() => _rail = o.rail.id)),
            ]))),
          if (_kind == TransferKind.amana || _kind == TransferKind.qr)
            gutter(Block(tl('How it travels'), child: Text(_kind == TransferKind.qr ? tl('LANKAQR · instant, no fee. Limits: {0} a payment.', [Money.format(repo.rail('LANKAQR').maxMinor)]) : tl('Amãna to Amãna · instant, no fee.'), style: context.t.body))),
          if (_kind != TransferKind.qr) gutter(Block(tl('Purpose'), child: PurposeChips(purposes: repo.purposes, value: _purpose, onChanged: (v) => setState(() => _purpose = v)))),
          gutter(Padding(padding: const EdgeInsets.only(top: Sp.lg), child: AmanaTextField(label: tl('Reference (optional)'), hint: tl('Shown to the recipient'), controller: _note, maxLength: 40, textInputAction: TextInputAction.done))),
          if (_kind != TransferKind.qr)
            gutter(Block(tl('When'), child: WhenControl(
              when: _when, onWhen: (w) => setState(() => _when = w), date: _date!, onDate: (d) => setState(() => _date = d), today: repo.today, day: _day, onDay: (d) => setState(() => _day = d),
              monthlyAllowed: _payee != null || _kind == TransferKind.own,
            ))),
        ] else if (_own == _OwnMode.toPot)
          gutter(Padding(padding: const EdgeInsets.only(top: Sp.lg), child: Note(tl('Setting aside moves nothing out of {0}. It simply stops that part counting as free to spend.', [_from!.name])))),
        const SliverToBoxAdapter(child: SizedBox(height: Sp.xxl)),
      ],
    );
  }

  // ---------------------------------------------------------------- pot done

  Widget _potDoneView(String title) {
    final c = context.c;
    final t = context.t;
    final d = _potDone!;
    return PayPage(
      title: d.into ? tl('Set aside') : tl('Released'), showBack: false,
      bar: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(label: tl('Done'), onPressed: () => Navigator.of(context).maybePop()),
        const SizedBox(height: Sp.sm),
        AmanaButton(label: tl('Open the pot'), variant: ButtonVariant.quiet, onPressed: () => Routes.toPotDetail(context, d.pot.id)),
      ]),
      slivers: [
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(LucideIcons.circleCheck, color: c.profit, size: 20), const SizedBox(width: Sp.sm), Text(d.into ? tl('Set aside in "{0}"', [d.pot.name]) : tl('Released from "{0}"', [d.pot.name]), style: t.label.copyWith(color: c.profit, fontWeight: FontWeight.w600))]),
            const SizedBox(height: Sp.md),
            MoneyText(d.amount, size: 44, weight: FontWeight.w600, settle: true, direction: d.into ? tl('set aside') : 'released'),
            const SizedBox(height: Sp.xl),
            FactRow(tl('Pot now holds'), Money.format(d.pot.balanceMinor)),
            FactRow(tl('Free to spend'), Money.format(d.freeAfter), detail: 'in ${d.accountName}'),
            FactRow(tl('Fee'), 'None', divider: false),
            Note(tl('Nothing left your account. This was a re-labelling of your own money.')),
          ]),
        )),
      ],
    );
  }
}

Future<String?> readClipboardText() async {
  final d = await Clipboard.getData(Clipboard.kTextPlain);
  return d?.text;
}
