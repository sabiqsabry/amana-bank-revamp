// Account detail: serif balance, what you can use (balance, holds, pots) explained plainly, profit sharing, actions, recent activity.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/feedback.dart';
import '../../design/components/group.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/share_bar.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/rules.dart';
import '../../domain/l10n.dart';
import '../../l10n/strings.dart';
import 'acc_strings.dart';
import 'txn_ui.dart';
import '../../l10n/tr.dart';

class AccountDetailScreen extends StatefulWidget {
  const AccountDetailScreen({super.key, required this.accountId});
  final String accountId;
  @override
  State<AccountDetailScreen> createState() => _AccountDetailScreenState();
}

class _AccountDetailScreenState extends State<AccountDetailScreen> {
  bool _skeleton = false;
  Timer? _timer;

  Future<void> _refresh() async {
    _timer = Timer(const Duration(milliseconds: 300), () { if (mounted) setState(() => _skeleton = true); });
    try {
      await context.repo.refresh();
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    } finally {
      _timer?.cancel();
      if (mounted) setState(() => _skeleton = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final Account a;
    try {
      a = repo.account(widget.accountId);
    } catch (_) {
      return PageScaffold(title: context.tr(AStr.accounts), child: ErrorState(title: tl('Account not found'), body: tl('This account is no longer listed. Go back and pick another.'), onRetry: () => Navigator.of(context).maybePop()));
    }
    final contracts = [for (final id in a.contractIds) repo.contract(id)];
    final holds = repo.recentTransactions(limit: 400, accountId: a.id).where((x) => x.status == TxnStatus.pending || x.status == TxnStatus.held).toList();
    final holdDebits = holds.where((x) => x.amount < 0).toList();
    final recent = repo.recentTransactions(limit: 5, accountId: a.id);
    final ps = a.profitSharing;
    final lastProfit = repo.profitStatements(accountId: a.id).firstOrNull;
    return PageScaffold(
      title: a.name,
      subtitle: '${a.maskedNumber} \u00b7 ${a.branch}',
      onRefresh: _refresh,
      banner: repo.sim.offline ? AmanaBanner(kind: BannerKind.offline, text: context.tr(Str.offlineBanner)) : null,
      slivers: gutter([
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.xs, Sp.sm, Sp.xs, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${context.tr(AStr.balance)} \u00b7 ${context.tr(Str.asOf)} ${Dates.time(repo.nowIso)}', style: t.labelMuted),
                const SizedBox(height: Sp.xs),
                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: MoneyText(a.balanceMinor, size: 46, weight: FontWeight.w600, settle: true)),
                const SizedBox(height: Sp.xs),
                ContractChips(contracts: contracts),
              ]),
            ),
            _Actions(account: a),
            if (a.isTerm) _TermBlock(account: a) else _CanUse(account: a),
            if (holds.isNotEmpty && !a.isTerm)
              Section(title: '${context.tr(AStr.onHold)} \u00b7 ${holdDebits.length}', children: [for (final h in holds) _HoldRow(txn: h)]),
            if (ps != null)
              Section(title: tl('Profit sharing'), footer: '${ps.label}. ${context.tr(AStr.announcedNote)}', children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.lg),
                  child: ShareBar(customerBps: ps.customerPct * 100, semanticLabel: tl('Profit sharing ratio. You {0} percent, Amãna {1} percent', [ps.customerPct, ps.bankPct])),
                ),
                if (lastProfit != null)
                  Tappable(
                    onTap: () => Routes.toProfitStatement(context, accountId: a.id), radius: Rad.sm, minSize: 56,
                    semanticLabel: tl('Last announced profit {0} for {1}. Open the profit statement.', [Money.spoken(lastProfit.profitMinor), Dates.monthYear(lastProfit.month, context.lang)]), excludeSemantics: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Sp.md),
                      child: Row(children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(tl('Last announced profit · {0}', [Dates.monthYear(lastProfit.month, context.lang)]), style: t.labelMuted),
                          MoneyText(lastProfit.profitMinor, size: 20, color: c.profit, signed: true, direction: 'credit'),
                        ])),
                        Icon(LucideIcons.chevronRight, size: 18, color: c.muted),
                      ]),
                    ),
                  ),
              ]),
            Section(
              title: context.tr(Str.recentActivity),
              action: context.tr(Str.seeAll),
              onAction: () => Routes.toHistory(context, accountId: a.id),
              footer: context.tr(Str.illustrative),
              children: _skeleton
                  ? const [SkeletonRow(leading: true), SkeletonRow(leading: true)]
                  : recent.isEmpty
                      ? [EmptyState(compact: true, title: tl('No activity yet'), body: tl('Payments in and out of this account will appear here.'), actionLabel: context.tr(AStr.send), onAction: () => Routes.toTransfer(context))]
                      : [for (final x in recent) TxnTile(txn: x, last: true)],
            ),
            const SizedBox(height: Sp.xl),
          ]),
        ),
      ]),
    );
  }
}

/// A single row of text actions separated by hairlines (not a tile grid).
class _Actions extends StatelessWidget {
  const _Actions({required this.account});
  final Account account;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = <(IconData, String, VoidCallback)>[
      (LucideIcons.arrowUpRight, context.tr(AStr.send), () => Routes.toTransfer(context, args: account.isTerm ? null : TransferArgs(kind: TransferKind.amana))),
      (LucideIcons.listFilter, context.tr(AStr.history), () => Routes.toHistory(context, accountId: account.id)),
      (LucideIcons.fileText, tl('Statements'), () => Routes.toStatements(context, accountId: account.id)),
      if (account.profitSharing != null) (LucideIcons.chartPie, tl('Profit'), () => Routes.toProfitStatement(context, accountId: account.id)),
    ];
    Widget cell(BuildContext context, (IconData, String, VoidCallback) it) => Expanded(
          child: Tappable(
            onTap: it.$3, semanticLabel: it.$2, excludeSemantics: true, radius: Rad.sm, minSize: 64, scale: 0.97,
            child: Container(
              width: double.infinity, alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: Sp.md, horizontal: 2),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
                Icon(it.$1, size: 20, color: c.primary),
                const SizedBox(height: 4),
                Text(it.$2, style: context.t.caption.copyWith(color: c.ink, fontWeight: FontWeight.w500), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
        );
    // At large text sizes (or in Sinhala/Tamil) four across would break words mid-way, so go two by two.
    final perRow = MediaQuery.textScalerOf(context).scale(1) > 1.15 || context.lang != Lang.en ? 2 : items.length;
    final rows = <Widget>[];
    for (var r = 0; r < items.length; r += perRow) {
      final slice = items.skip(r).take(perRow).toList();
      rows.add(Row(children: [
        for (final it in slice) cell(context, it),
        for (var k = slice.length; k < perRow; k++) const Expanded(child: SizedBox()),
      ]));
    }
    return Padding(padding: const EdgeInsets.only(top: Sp.lg), child: Group(padding: const EdgeInsets.all(Sp.xs), children: rows));
  }
}

/// Balance, minus holds, equals available; minus pots, equals free to spend. Shown as arithmetic.
class _CanUse extends StatelessWidget {
  const _CanUse({required this.account});
  final Account account;
  @override
  Widget build(BuildContext context) {
    final a = account;
    final t = context.t;
    final c = context.c;
    Widget line(String label, int minor, {bool minus = false, bool strong = false, String? hint}) => Container(
          padding: const EdgeInsets.symmetric(vertical: Sp.md),
          child: Semantics(
            container: true,
            label: '$label ${minus ? 'minus ' : ''}${context.hideBalances ? 'hidden' : Money.spoken(minor)}${hint == null ? '' : '. $hint'}',
            child: ExcludeSemantics(
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                SizedBox(width: 18, child: Text(minus ? Money.minus : (strong ? '=' : ''), style: t.bodyStrong.copyWith(color: c.muted))),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: strong ? t.bodyStrong : t.body),
                  if (hint != null) Text(hint, style: t.caption),
                ])),
                MoneyText(minor, size: strong ? 18 : 16, showCode: false, weight: strong ? FontWeight.w600 : FontWeight.w500, color: strong ? c.ink : c.ink),
              ]),
            ),
          ),
        );
    return Section(
      title: context.tr(AStr.whatYouCanUse),
      footer: a.minimumBalanceMinor > 0 ? tl('Minimum balance for this account: {0}.', [Money.format(a.minimumBalanceMinor)]) : null,
      children: [
        line(context.tr(AStr.balance), a.balanceMinor),
        line(context.tr(AStr.onHold), a.holdsMinor, minus: true, hint: a.holdsMinor == 0 ? tl('Nothing is on hold.') : tl('Already promised: card authorisations and payments in flight.')),
        line(context.tr(AStr.available), a.availableMinor, strong: true),
        line(context.tr(AStr.inPots), a.potsTotalMinor, minus: true, hint: a.potsTotalMinor == 0 ? null : tl('Still in this account, set aside for your goals.')),
        line(context.tr(AStr.freeToSpend), a.freeToSpendMinor, strong: true),
      ],
    );
  }
}

class _TermBlock extends StatelessWidget {
  const _TermBlock({required this.account});
  final Account account;
  @override
  Widget build(BuildContext context) {
    final a = account;
    final term = a.term!;
    return Section(title: tl('Term investment'), footer: term.indicativeNote, children: [
      KeyValue(tl('Opened'), Dates.format(Ymd.parse(term.openedOn), context.lang), divider: false),
      KeyValue(tl('Matures'), Dates.format(Ymd.parse(term.maturityDate), context.lang), divider: false),
      KeyValue(tl('Term'), tl('{0} months', [term.tenorMonths]), divider: false),
      KeyValue(tl('Certificate'), term.certificateNo, mono: true, divider: false),
      Padding(padding: const EdgeInsets.symmetric(vertical: Sp.lg), child: ShareBar(customerBps: term.customerPct * 100, semanticLabel: tl('Profit sharing ratio for this term. You {0} percent, Amãna {1} percent', [term.customerPct, term.bankPct]))),
      AmanaButtonLink(label: tl('Open term investment'), onTap: () => Routes.toInvestmentDetail(context, a.id)),
    ]);
  }
}

class AmanaButtonLink extends StatelessWidget {
  const AmanaButtonLink({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tappable(
        onTap: onTap, semanticLabel: label, excludeSemantics: true, radius: Rad.sm, minSize: kTap,
        child: Padding(padding: const EdgeInsets.symmetric(vertical: Sp.sm), child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(label, style: context.t.bodyStrong.copyWith(color: context.c.primary))),
          const SizedBox(width: 4),
          Icon(LucideIcons.arrowRight, size: 16, color: context.c.primary),
        ])),
      );
}

class _HoldRow extends StatelessWidget {
  const _HoldRow({required this.txn});
  final Transaction txn;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final why = statusExplanation(txn, context.repo);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Sp.md),
      child: Semantics(
        container: true, label: '${txn.description}, ${statusWord(context, txn.status)}, ${context.hideBalances ? 'amount hidden' : Money.spoken(txn.amount.abs())}. $why',
        child: ExcludeSemantics(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(txn.status == TxnStatus.held ? LucideIcons.lock : LucideIcons.hourglass, size: 18, color: c.warning),
            const SizedBox(width: Sp.md),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(txn.description, style: t.bodyStrong, maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(why ?? '', style: t.caption),
            ])),
            const SizedBox(width: Sp.md),
            MoneyText(txn.amount.abs(), size: 16, color: c.warning),
          ]),
        ),
      ),
    );
  }
}
