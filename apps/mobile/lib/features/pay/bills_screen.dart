// Bills: saved bills (with due dates and reminders), the biller directory, a simulated amount lookup,
// then the same review, authorise and result pipeline on the bill rail.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/list_row.dart';
import '../../design/components/section_header.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/sheet.dart';
import '../../design/haptics.dart';
import '../../design/page_transitions.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/rules.dart';
import 'amount_step.dart';
import 'pay_flow.dart';
import 'pay_widgets.dart';
import '../../l10n/tr.dart';

/// Demo-only reminder switches (kept for the session; a real app would store them on the server).
abstract final class BillReminders {
  static final Set<String> on = <String>{'bill-ceb'};
}

Ymd nextDue(Ymd today, int dueDay) {
  final d = dueDay.clamp(1, 28);
  var n = Ymd(today.y, today.m, d);
  if (n.compareTo(today) < 0) n = n.addMonths(1);
  return n;
}

IconData billerIcon(String category) => switch (category) {
      'Electricity' => LucideIcons.zap,
      'Water' => LucideIcons.droplets,
      'Gas' => LucideIcons.flame,
      _ => LucideIcons.smartphone,
    };

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key, this.billAccountId});
  final String? billAccountId;
  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.billAccountId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _open(widget.billAccountId!); });
    }
  }

  Future<void> _open(String id) => Navigator.of(context).push(amanaRoute<void>(BillPayPage(billAccountId: id)));

  Future<void> _add() async {
    final b = await Navigator.of(context).push<BillAccount>(amanaRoute<BillAccount>(const BillerDirectoryPage()));
    if (b != null && mounted) _open(b.id);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final today = repo.today;
    final bills = [...repo.billAccounts]..sort((a, b) => nextDue(today, a.dueDay).compareTo(nextDue(today, b.dueDay)));
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) => PayPage(
        title: tl('Pay a bill'),
        bar: AmanaButton(label: tl('Add a bill'), icon: LucideIcons.plus, variant: ButtonVariant.secondary, onPressed: _add),
        slivers: [
          gutter(SectionHeader(tl('Saved bills'), padding: const EdgeInsets.fromLTRB(0, Sp.sm, 0, Sp.xs))),
          if (bills.isEmpty)
            gutter(EmptyState(compact: true, title: tl('No saved bills'), body: tl('Add CEB, SLT, Dialog or another biller once. Then paying takes a few taps, and we remind you before it is due.'), icon: LucideIcons.receipt, actionLabel: tl('Add a bill'), onAction: _add))
          else
            GroupSliver(sliver: SliverList.builder(
              itemCount: bills.length,
              itemBuilder: (ctx, i) {
                final b = bills[i];
                final bl = repo.biller(b.billerId);
                final due = nextDue(today, b.dueDay);
                final days = today.daysUntil(due);
                final soon = days <= 3;
                return ListRow(
                    title: b.nickname, divider: i < bills.length - 1, minHeight: 72, leading: Monogram(bl.short, icon: billerIcon(bl.category), size: 44), onTap: () => _open(b.id),
                    subtitle: tl('{0} · {1}\nDue {2}{3}', [bl.short, b.reference, Dates.short(due), days == 0 ? ' (today)' : ' · in $days days']),
                    semanticLabel: tl('{0}, {1}, reference {2}, due {3}, usually {4}{5}', [b.nickname, bl.name, b.reference, Dates.format(due), Money.spoken(b.typicalAmountMinor), BillReminders.on.contains(b.id) ? ', reminder on' : '']),
                    trailing: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      if (b.typicalAmountMinor > 0) Text('~${Money.formatWhole(b.typicalAmountMinor)}', style: t.figure),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        if (BillReminders.on.contains(b.id)) Padding(padding: const EdgeInsets.only(right: 4), child: Icon(LucideIcons.bell, size: 12, color: c.muted)),
                        Flexible(child: Text(soon ? tl('Due soon') : tl('Usual'), style: t.caption.copyWith(color: soon ? c.warning : c.muted, fontWeight: soon ? FontWeight.w600 : FontWeight.w400), textAlign: TextAlign.end)),
                      ]),
                    ]),
                );
              },
            )),
          gutter(Note(tl('Amounts shown with ~ are what you usually pay. The real amount is looked up when you pay (simulated in this concept).')), bottom: Sp.xxl),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ directory

class BillerDirectoryPage extends StatefulWidget {
  const BillerDirectoryPage({super.key});
  @override
  State<BillerDirectoryPage> createState() => _BillerDirectoryPageState();
}

class _BillerDirectoryPageState extends State<BillerDirectoryPage> {
  String _q = '';

  Future<void> _addFor(Biller b) async {
    final r = await showAmanaSheet<BillAccount>(context, semanticLabel: tl('Add {0}', [b.short]), builder: (ctx) => _AddBillSheet(biller: b));
    if (r != null && mounted) Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final q = _q.trim().toLowerCase();
    final list = repo.billers.where((b) => q.isEmpty || b.name.toLowerCase().contains(q) || b.short.toLowerCase().contains(q) || b.category.toLowerCase().contains(q)).toList();
    final cats = {for (final b in list) b.category}.toList();
    return PayPage(
      title: tl('Add a bill'),
      slivers: [
        gutter(AmanaTextField(label: tl('Find a biller'), hint: tl('CEB, water, mobile…'), onChanged: (v) => setState(() => _q = v), prefix: Icon(LucideIcons.search, size: 18, color: c.muted)), top: Sp.sm),
        if (list.isEmpty) gutter(EmptyState(compact: true, title: tl('No biller matches'), body: tl('Try the short name, like SLT or Dialog.'), icon: LucideIcons.searchX)),
        for (final cat in cats) ...[
          gutter(SectionHeader(cat, padding: const EdgeInsets.fromLTRB(0, Sp.xl, 0, Sp.xs))),
          GroupSliver(sliver: SliverList.builder(
            itemCount: list.where((b) => b.category == cat).length,
            itemBuilder: (ctx, i) {
              final inCat = list.where((b) => b.category == cat).toList();
              final b = inCat[i];
              return ListRow(title: b.name, subtitle: '${b.short} · ${b.referenceLabel}', leading: Monogram(b.short, icon: billerIcon(b.category), size: 44), divider: i < inCat.length - 1, onTap: () => _addFor(b));
            },
          )),
        ],
        gutter(Text(tl('Biller names are listed for the demo. No biller is connected.'), style: t.disclosure), top: Sp.lg, bottom: Sp.xxl),
      ],
    );
  }
}

class _AddBillSheet extends StatefulWidget {
  const _AddBillSheet({required this.biller});
  final Biller biller;
  @override
  State<_AddBillSheet> createState() => _AddBillSheetState();
}

class _AddBillSheetState extends State<_AddBillSheet> {
  late final _nick = TextEditingController(text: widget.biller.short);
  final _ref = TextEditingController();
  String? _err;
  bool _busy = false;

  @override
  void dispose() {
    _nick.dispose();
    _ref.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() { _busy = true; _err = null; });
    try {
      final b = await context.repo.addBillAccount(billerId: widget.biller.id, nickname: _nick.text, reference: _ref.text.replaceAll(RegExp(r'\s'), ''));
      Haptics.light();
      if (mounted) Navigator.of(context).pop(b);
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _err = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.biller;
    return SheetScaffold(
      title: b.name,
      footer: AmanaButton(label: tl('Save bill'), loading: _busy, onPressed: _save),
      child: Column(children: [
        AmanaTextField(label: b.referenceLabel, hint: b.referenceHint, controller: _ref, keyboardType: TextInputType.number, error: _err, autofocus: true, textInputAction: TextInputAction.next, fieldKey: const ValueKey('bill-ref')),
        const SizedBox(height: Sp.lg),
        AmanaTextField(label: tl('Nickname'), helper: tl('So you can tell your bills apart'), controller: _nick, maxLength: 28, textInputAction: TextInputAction.done),
      ]),
    );
  }
}

// ------------------------------------------------------------------ pay one bill

class BillPayPage extends StatefulWidget {
  const BillPayPage({super.key, required this.billAccountId});
  final String billAccountId;
  @override
  State<BillPayPage> createState() => _BillPayPageState();
}

class _BillPayPageState extends State<BillPayPage> {
  late final String _draftId = PayFlow.newDraftId(context.repo);
  String _amount = '';
  int? _due;
  bool _loading = true, _failed = false;
  late Account _from = context.repo.accounts.firstWhere((a) => !a.isTerm);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _lookup());
  }

  Future<void> _lookup() async {
    setState(() { _loading = true; _failed = false; });
    try {
      final v = await context.repo.fetchBillAmount(widget.billAccountId);
      if (!mounted) return;
      final (m, c) = Money.parts(v);
      setState(() { _due = v; _loading = false; if (_amount.isEmpty) _amount = c == '00' ? m.replaceAll(',', '') : '${m.replaceAll(',', '')}.$c'; });
    } on RepositoryException {
      if (mounted) setState(() { _loading = false; _failed = true; });
    }
  }

  TransferDraft _draft() => TransferDraft(id: _draftId, kind: TransferKind.bill, fromAccountId: _from.id, amountMinor: Money.parse(_amount) ?? 0, billAccountId: widget.billAccountId);

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final bill = repo.billAccounts.where((b) => b.id == widget.billAccountId).firstOrNull;
    if (bill == null) return PayPage(title: tl('Bill'), slivers: [SliverToBoxAdapter(child: EmptyState(title: tl('This bill was removed'), body: tl('It is no longer in your saved bills.'), icon: LucideIcons.receipt, actionLabel: tl('Back'), onAction: () => Navigator.of(context).maybePop()))]);
    final bl = repo.biller(bill.billerId);
    final q = repo.quote(_draft());
    final minor = Money.parse(_amount) ?? 0;
    final problem = minor > 0 && q.problems.any((p) => p.code != 'amount_required' && p.code != 'recipient_required');
    final due = nextDue(repo.today, bill.dueDay);
    final remind = BillReminders.on.contains(bill.id);
    final check = problem
        ? q.problems.firstWhere((p) => p.code != 'amount_required' && p.code != 'recipient_required').message
        : (minor == 0 ? tl('Free to spend: {0} in {1}', [Money.format(_from.freeToSpendMinor), _from.name]) : tl('After this: {0} free to spend', [Money.format(_from.freeToSpendMinor - minor)]));
    return PayPage(
      title: bill.nickname,
      subtitle: bl.name,
      bar: AmanaButton(label: tl('Review'), icon: LucideIcons.arrowRight, onPressed: minor > 0 && q.ok ? () => Routes.toReview(context, _draft()) : null),
      actions: [HeaderAction(icon: LucideIcons.trash2, label: tl('Remove this bill'), onTap: () => _remove(bill))],
      slivers: [
        gutter(RecipientStrip(name: bl.name, detail: '${bl.referenceLabel}: ${bill.reference}', icon: billerIcon(bl.category)), top: Sp.sm),
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.md),
          child: _loading
              ? const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Skeleton(width: 220, height: 18), SizedBox(height: 8), Skeleton(width: 140, height: 14)])
              : _failed
                  ? AmanaBanner(kind: BannerKind.warning, text: tl('We could not look up the amount. Enter it yourself, or try again.'), actionLabel: tl('Try again'), onAction: _lookup)
                  : Semantics(
                      liveRegion: true,
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(LucideIcons.badgeCheck, size: 18, color: c.profit),
                        const SizedBox(width: Sp.sm),
                        Expanded(child: Text(tl('Amount due {0} · due {1}. Looked up just now (simulated).', [Money.format(_due!), Dates.short(due)]), style: t.label)),
                      ]),
                    ),
        )),
        if (!_loading && _due != null)
          gutter(Padding(
            padding: const EdgeInsets.only(top: Sp.md),
            child: Wrap(spacing: Sp.sm, runSpacing: Sp.sm, children: [
              ChoiceChipX(tl('Pay amount due'), selected: minor == _due, onTap: () { final (m, cc) = Money.parts(_due!); setState(() => _amount = cc == '00' ? m.replaceAll(',', '') : '${m.replaceAll(',', '')}.$cc'); }),
              ChoiceChipX(tl('Other amount'), selected: minor != _due, onTap: () => setState(() => _amount = '')),
            ]),
          )),
        gutter(AmountEntry(text: _amount, onKey: (k) => setState(() => _amount = k == 'clear' ? '' : applyPadKey(_amount, k)), checkLine: check, problem: problem, label: tl('Bill amount')), top: Sp.md),
        gutter(Block(tl('Pay from'), top: Sp.lg, child: FromRow(account: _from, label: tl('Account'), onTap: () async {
          final a = await pickAccount(context, accounts: repo.accounts.where((x) => !x.isTerm).toList(), selectedId: _from.id);
          if (a != null) setState(() => _from = a);
        }))),
        gutter(Block(tl('How it travels'), child: Text(tl('Bill payment · no fee · the biller is told the same day.'), style: t.body))),
        gutter(Block(tl('Reminder'), child: ToggleRow(
          title: tl('Remind me 3 days before'), subtitle: tl('Next reminder {0}, for the bill due {1}', [dateShort(due.addDays(-3).compareTo(repo.today) < 0 ? repo.today : due.addDays(-3)), dateShort(due)]),
          value: remind, divider: false, onChanged: (v) => setState(() { v ? BillReminders.on.add(bill.id) : BillReminders.on.remove(bill.id); }),
        ))),
        const SliverToBoxAdapter(child: SizedBox(height: Sp.xxl)),
      ],
    );
  }

  Future<void> _remove(BillAccount bill) async {
    final ok = await confirmDestructive(context, title: tl('Remove {0}?', [bill.nickname]), body: tl('It leaves your saved bills. Payments you already made stay in your history.'), confirmLabel: tl('Remove bill'));
    if (!ok || !mounted) return;
    try {
      await context.repo.removeBillAccount(bill.id);
      BillReminders.on.remove(bill.id);
      if (mounted) Navigator.of(context).pop();
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    }
  }
}
