// Accounts tab: the total, one row per account, then the documents and tools. Profit sharing is drawn on
// each account's own screen rather than repeated here.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/feedback.dart';
import '../../design/components/list_row.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/group.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/strings.dart';
import 'acc_strings.dart';
import '../../l10n/tr.dart';

class AccountsListScreen extends StatefulWidget {
  const AccountsListScreen({super.key});
  @override
  State<AccountsListScreen> createState() => _AccountsListScreenState();
}

class _AccountsListScreenState extends State<AccountsListScreen> {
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
    final accounts = repo.accounts;
    final free = accounts.where((a) => !a.isTerm).fold<int>(0, (s, a) => s + a.freeToSpendMinor);
    return PageScaffold(
      title: context.tr(AStr.accounts),
      showBack: false,
      onRefresh: _refresh,
      banner: repo.sim.offline ? AmanaBanner(kind: BannerKind.offline, text: context.tr(Str.offlineBanner)) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.xs),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr(Str.youHold), style: t.labelMuted),
            const SizedBox(height: Sp.xs),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: MoneyText(repo.totalBalanceMinor, size: 34, weight: FontWeight.w600, settle: true)),
            const SizedBox(height: 2),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('${context.tr(AStr.freeToSpend)}  ', style: t.labelMuted),
              MoneyText(free, size: 16, showCode: false),
            ]),
          ]),
        ),
        Section(
          children: _skeleton
              ? const [SkeletonRow(), SkeletonRow(), SkeletonRow()]
              : [for (final a in accounts) _AccountEntry(account: a)],
        ),
        Section(title: context.tr(AStr.services), footer: context.tr(Str.illustrative), children: [
          _Link(icon: LucideIcons.listFilter, title: context.tr(AStr.history), onTap: () => Routes.toHistory(context)),
          _Link(icon: LucideIcons.chartPie, title: context.tr(AStr.profitStatement), onTap: () => Routes.toProfitStatement(context)),
          _Link(icon: LucideIcons.fileText, title: context.tr(AStr.statements), onTap: () => Routes.toStatements(context)),
          _Link(icon: LucideIcons.creditCard, title: context.tr(Str.cards), onTap: () => Routes.toCards(context)),
        ]),
        const SizedBox(height: Sp.xl),
      ]),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListRow(
        title: title, onTap: onTap, chevron: true, minHeight: 56,
        leading: ExcludeSemantics(child: Icon(icon, size: 22, color: context.c.primary)),
      );
}

/// One account: name, what it is held as, the balance.
class _AccountEntry extends StatelessWidget {
  const _AccountEntry({required this.account});
  final Account account;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final a = account;
    final names = [for (final id in a.contractIds) repo.contract(id).name.of(context.lang)];
    final sub = a.isTerm
        ? tl('matures {0} · {1} months', [Dates.format(Ymd.parse(a.term!.maturityDate), context.lang), a.term!.tenorMonths])
        : '${context.tr(AStr.available)} ${context.hideBalances ? Money.mask : Money.formatWhole(a.availableMinor, code: false)}';
    return ListRow(
      title: a.name,
      subtitle: '${names.join(' · ')} · ${a.number.substring(a.number.length - 4)}\n$sub',
      trailing: MoneyText(a.balanceMinor, size: 17, showCode: false, weight: FontWeight.w600, settle: true),
      onTap: () => Routes.toAccountDetail(context, a.id),
      minHeight: 88,
      semanticLabel: tl('{0}, {1}, held as {2}. Balance {3}. {4}', [a.name, a.maskedNumber, names.join(' and '), context.hideBalances ? 'hidden' : Money.spoken(a.balanceMinor), sub]),
    );
  }
}
