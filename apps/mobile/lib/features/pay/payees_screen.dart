// Payees: list (favourites first), search, add (paste allowed, account holder verified), edit, delete with an undo bar.
// In pick mode a tap returns the Payee to the caller.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/list_row.dart';
import '../../design/components/sheet.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import 'pay_widgets.dart';
import 'transfer_screen.dart' show demoBranches, readClipboardText;
import '../../l10n/tr.dart';

class PayeesScreen extends StatefulWidget {
  const PayeesScreen({super.key, this.pick = false});
  final bool pick;
  @override
  State<PayeesScreen> createState() => _PayeesScreenState();
}

class _PayeesScreenState extends State<PayeesScreen> {
  String _q = '';
  final Set<String> _hidden = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // A short skeleton so the list never pops in; data is already local.
    Future<void>.delayed(const Duration(milliseconds: 250), () { if (mounted) setState(() => _loading = false); });
  }

  @override
  void dispose() {
    UndoBar.flush();
    super.dispose();
  }

  Future<void> _add() async {
    final p = await showAmanaSheet<Payee>(context, semanticLabel: tl('Add a payee'), builder: (_) => const _PayeeForm());
    if (p != null && mounted) AmanaToast.show(context, tl('{0} saved', [p.displayName]), kind: BannerKind.success);
  }

  Future<void> _open(Payee p) async {
    if (widget.pick) {
      Navigator.of(context).pop(p);
      return;
    }
    final act = await showAmanaSheet<String>(context, semanticLabel: p.displayName, builder: (ctx) {
      final t = ctx.t;
      return SheetScaffold(
        title: p.displayName,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FactRow(tl('Account holder'), p.name),
          FactRow(tl('Bank'), p.bankName, detail: p.branch),
          FactRow(tl('Account'), p.accountNumber, mono: true, divider: false),
          const SizedBox(height: Sp.lg),
          AmanaButton(label: tl('Send money'), icon: LucideIcons.send, onPressed: () => Navigator.of(ctx).pop('send')),
          const SizedBox(height: Sp.sm),
          Row(children: [
            Expanded(child: AmanaButton(label: tl('Edit'), icon: LucideIcons.pencil, variant: ButtonVariant.secondary, compact: true, onPressed: () => Navigator.of(ctx).pop('edit'))),
            const SizedBox(width: Sp.md),
            Expanded(child: AmanaButton(label: tl('Delete'), icon: LucideIcons.trash2, variant: ButtonVariant.destructive, compact: true, onPressed: () => Navigator.of(ctx).pop('delete'))),
          ]),
          const SizedBox(height: Sp.sm),
          Text(tl('Deleting is reversible for a few seconds.'), style: t.caption),
        ]),
      );
    });
    if (!mounted) return;
    switch (act) {
      case 'send':
        Routes.toTransfer(context, args: TransferArgs(payeeId: p.id));
      case 'edit':
        final r = await showAmanaSheet<Payee>(context, semanticLabel: tl('Edit payee'), builder: (_) => _PayeeForm(existing: p));
        if (r != null && mounted) AmanaToast.show(context, tl('Saved'), kind: BannerKind.success);
      case 'delete':
        _delete(p);
    }
  }

  void _delete(Payee p) {
    final repo = context.repo;
    setState(() => _hidden.add(p.id));
    UndoBar.show(
      context, message: tl('{0} deleted', [p.displayName]),
      onUndo: () { if (mounted) setState(() => _hidden.remove(p.id)); },
      onExpire: () async {
        try {
          await repo.deletePayee(p.id);
        } on RepositoryException catch (e) {
          if (mounted) {
            setState(() => _hidden.remove(p.id));
            AmanaToast.show(context, e.message, kind: BannerKind.error);
          }
        }
      },
    );
  }

  Future<void> _fav(Payee p) async {
    try {
      await context.repo.updatePayee(p.id, favourite: !p.favourite);
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final q = _q.trim().toLowerCase();
    final all = repo.payees.where((p) => !_hidden.contains(p.id)).toList()..sort((a, b) => a.favourite == b.favourite ? a.displayName.compareTo(b.displayName) : (a.favourite ? -1 : 1));
    final shown = all.where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.nickname.toLowerCase().contains(q) || p.bankName.toLowerCase().contains(q) || p.accountNumber.contains(q)).toList();
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) => PayPage(
        title: widget.pick ? tl('Choose a payee') : tl('Payees'),
        bar: AmanaButton(label: tl('Add a payee'), icon: LucideIcons.userPlus, onPressed: _add, variant: widget.pick ? ButtonVariant.secondary : ButtonVariant.primary),
        slivers: [
          gutter(AmanaTextField(label: tl('Search payees'), hint: tl('Name, nickname, bank or number'), onChanged: (v) => setState(() => _q = v), prefix: Icon(LucideIcons.search, size: 18, color: c.muted)), top: Sp.sm, bottom: Sp.sm),
          if (_loading)
            SliverList.builder(itemCount: 5, itemBuilder: (_, _) => const Padding(padding: EdgeInsets.symmetric(horizontal: Sp.gutter), child: SkeletonRow(leading: true)))
          else if (all.isEmpty)
            gutter(EmptyState(title: tl('No payees yet'), body: tl('Save the people and businesses you pay. We check the account holder\'s name first, so a typo cannot send money to a stranger.'), icon: LucideIcons.users, actionLabel: tl('Add a payee'), onAction: _add))
          else if (shown.isEmpty)
            gutter(EmptyState(compact: true, title: tl('No payee matches "{0}"', [_q]), body: tl('Check the spelling, or add them as a new payee.'), icon: LucideIcons.searchX))
          else
            GroupSliver(sliver: SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (ctx, i) {
                final p = shown[i];
                return ListRow(
                    title: p.displayName, subtitle: '${p.name} · ${p.bankName} ${p.maskedAccount}', leading: Monogram(p.name, size: 44), divider: i < shown.length - 1, minHeight: 68, chevron: false, onTap: () => _open(p),
                    semanticLabel: tl('{0}, {1}, {2}, account ending {3}{4}', [p.displayName, p.name, p.bankName, p.accountNumber.substring(p.accountNumber.length - 4), p.favourite ? ', favourite' : '']),
                    trailing: Tappable(
                      onTap: () { Haptics.tick(); _fav(p); }, semanticLabel: p.favourite ? tl('Remove {0} from favourites', [p.displayName]) : tl('Make {0} a favourite', [p.displayName]), radius: Rad.pill, minSize: 48, excludeSemantics: true,
                      child: SizedBox(width: 48, height: 48, child: Icon(LucideIcons.star, size: 20, color: p.favourite ? c.primary : c.muted)),
                    ),
                );
              },
            )),
          gutter(Note(tl('Account numbers are masked here. Open a payee to see the full number.')), top: Sp.md, bottom: Sp.xxl),
        ],
      ),
    );
  }
}

class _PayeeForm extends StatefulWidget {
  const _PayeeForm({this.existing});
  final Payee? existing;
  @override
  State<_PayeeForm> createState() => _PayeeFormState();
}

class _PayeeFormState extends State<_PayeeForm> {
  late final _nick = TextEditingController(text: widget.existing?.nickname ?? '');
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  final _acct = TextEditingController();
  String? _bank, _branch, _verified, _acctErr, _verifyErr, _saveErr, _nickErr;
  bool _verifying = false, _busy = false;

  bool get _edit => widget.existing != null;

  @override
  void dispose() {
    _nick.dispose();
    _name.dispose();
    _acct.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final digits = _acct.text.replaceAll(RegExp(r'[\s-]'), '');
    if (_bank == null) return setState(() => _verifyErr = tl('Choose the bank first.'));
    if (RegExp(r'\D').hasMatch(digits) || digits.length < 8) return setState(() => _acctErr = tl('Digits only, at least 8.'));
    setState(() { _verifying = true; _acctErr = null; _verifyErr = null; _verified = null; });
    try {
      final n = await context.repo.lookupAccountName(bankName: _bank!, accountNumber: digits);
      if (!mounted) return;
      setState(() { _verifying = false; _verified = n; _verifyErr = n == null ? tl('We could not find that account at {0}. Check the number and bank.', [_bank]) : null; if (n != null) _name.text = n; });
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _verifying = false; _verifyErr = e.message; });
    }
  }

  Future<void> _save() async {
    final repo = context.repo;
    if (_nick.text.trim().isEmpty) return setState(() => _nickErr = tl('Give this payee a nickname so you can tell them apart.'));
    setState(() { _busy = true; _saveErr = null; _nickErr = null; });
    try {
      final Payee p;
      if (_edit) {
        p = await repo.updatePayee(widget.existing!.id, name: _name.text.trim(), nickname: _nick.text.trim());
      } else {
        p = await repo.addPayee(NewPayee(name: _verified!, nickname: _nick.text, bankName: _bank!, branch: _branch ?? 'Head Office', accountNumber: _acct.text.replaceAll(RegExp(r'[\s-]'), '')));
      }
      if (mounted) Navigator.of(context).pop(p);
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _saveErr = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final canSave = _edit ? _name.text.trim().isNotEmpty : _verified != null;
    return SheetScaffold(
      title: _edit ? tl('Edit payee') : tl('Add a payee'),
      footer: AmanaButton(label: tl('Save payee'), loading: _busy, onPressed: canSave ? _save : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_edit) ...[
          AmanaTextField(label: tl('Account holder name'), controller: _name, onChanged: (_) => setState(() {})),
          const SizedBox(height: Sp.md),
          FactRow(tl('Account'), '${widget.existing!.bankName} ${widget.existing!.maskedAccount}', detail: tl('To change the account, add a new payee.'), divider: false),
        ] else ...[
          PickerField(label: tl('Bank'), value: _bank, placeholder: tl('Choose a bank'), onTap: () async {
            final v = await pickFromList(context, title: tl('Bank'), items: context.repo.banks, selected: _bank, searchLabel: tl('Search banks'));
            if (v != null) setState(() { _bank = v; _verified = null; _verifyErr = null; });
          }),
          const SizedBox(height: Sp.md),
          PickerField(label: tl('Branch'), value: _branch, placeholder: tl('Choose a branch'), onTap: () async {
            final v = await pickFromList(context, title: tl('Branch'), items: demoBranches, selected: _branch, searchLabel: tl('Search branches'));
            if (v != null) setState(() => _branch = v);
          }),
          const SizedBox(height: Sp.md),
          AmanaTextField(
            label: tl('Account number'), hint: tl('Paste or type the digits'), controller: _acct, keyboardType: TextInputType.number, error: _acctErr, fieldKey: const ValueKey('payee-acct'),
            onChanged: (_) => setState(() { _verified = null; _verifyErr = null; _acctErr = null; }),
            suffix: Tappable(
              onTap: () async { final d = await readClipboardText(); if (d != null) setState(() { _acct.text = d.replaceAll(RegExp(r'[\s-]'), ''); _verified = null; _verifyErr = null; }); },
              semanticLabel: tl('Paste account number'), radius: Rad.pill, minSize: 44, excludeSemantics: true, child: SizedBox(width: 44, height: 44, child: Icon(LucideIcons.clipboardPaste, size: 20, color: c.primary)),
            ),
          ),
          const SizedBox(height: Sp.md),
          if (_verified == null) AmanaButton(label: tl('Check the account holder'), icon: LucideIcons.badgeCheck, variant: ButtonVariant.secondary, loading: _verifying, onPressed: _verify),
          if (_verifyErr != null) Padding(padding: const EdgeInsets.only(top: Sp.md), child: AmanaBanner(kind: BannerKind.error, text: _verifyErr!)),
          if (_verified != null) AmanaBanner(kind: BannerKind.success, title: tl('Account holder'), text: tl('{0}. If this is not who you mean, change the number.', [_verified])),
        ],
        const SizedBox(height: Sp.md),
        AmanaTextField(label: tl('Nickname'), hint: 'Umma, Landlord, Tutor…', controller: _nick, maxLength: 24, error: _nickErr, onChanged: (_) => setState(() => _nickErr = null)),
        if (_saveErr != null) Padding(padding: const EdgeInsets.only(top: Sp.md), child: AmanaBanner(kind: BannerKind.error, text: _saveErr!)),
      ]),
    );
  }
}
