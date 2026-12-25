// Plan tab: what you give, what you set aside and invest, and what you owe, each with one line of live status.
// The hub never reads account balances for Zakat: it only shows the date and the last payment.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/money_text.dart';
import '../../design/components/group.dart';
import '../../design/components/list_row.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import '../../l10n/plan_strings.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class PlanHubScreen extends StatelessWidget {
  const PlanHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final lang = context.lang;
    final today = repo.today;
    final z = repo.zakat;
    final cal = repo.calendar;

    // ---- live statuses (no balances are read for Zakat)
    final zakatDate = Dates.format(Ymd.parse(z.nextGregorianApprox), lang);
    final last = repo.zakatHistory.first;
    final ru = repo.roundUp;
    final puts = repo.pots;
    final hajj = puts.where((p) => p.id == 'pot-hajj').firstOrNull;
    final hajjStatus = hajj == null ? null : potStatus(hajj, today);
    final terms = repo.accounts.where((a) => a.isTerm).toList();
    final fins = repo.financing;
    final overdue = fins.whereType<Murabaha>().fold<int>(0, (a, m) => a + m.overdueCount);
    final nextDue = _nextDue(fins);
    final termTotal = terms.fold<int>(0, (a, e) => a + e.balanceMinor);
    final nextMaturity = (terms.where((a) => a.term != null).toList()..sort((a, b) => a.term!.maturityDate.compareTo(b.term!.maturityDate))).firstOrNull;

    String roundUpStatus() {
      if (!ru.enabled) return tl('Sadaqah round-up is off. Give when you choose.');
      if (ru.paused) return tl('Round-up is paused. Nothing is being added.');
      return tl('Round-up on: to the next {0}, capped at {1} a month.', [Money.formatWhole(ru.incrementMinor), Money.formatWhole(ru.monthlyCapMinor)]);
    }

    return PlanPage(
      title: context.tr(PlanStr.plan),
      subtitle: context.tr(PlanStr.planSub),
      onRefresh: () => repo.refresh(),
      slivers: [
        gutterSliver([
          SizedBox(height: Sp.sm),
          RamadanStrip(days: cal.daysToRamadan, date: Dates.format(Ymd.parse(cal.ramadanStartApprox), lang)),
          Section(title: tl('Giving'), children: [
            _PlanRow(
              icon: LucideIcons.handCoins,
              title: context.tr(PlanStr.zakat),
              status: tl('In {0} days · {1}', [z.daysAway, zakatDate]),
              onTap: () => Routes.toZakat(context),
              semanticLabel: tl('Zakat. Zakat date about {0}, in {1} days. Last paid {2}.', [zakatDate, z.daysAway, Money.spoken(last.totalMinor)]),
            ),
            _PlanRow(
              icon: LucideIcons.heartHandshake,
              title: context.tr(PlanStr.give),
              status: roundUpStatus(),
              figure: repo.roundUpThisMonthMinor,
              onTap: () => Routes.toGive(context),
            ),
          ]),
          Section(title: tl('Save and invest'), children: [
            _PlanRow(
              icon: LucideIcons.piggyBank,
              title: context.tr(PlanStr.pots),
              status: hajj == null || hajjStatus == null
                  ? tl('{0} pots set aside inside your savings.', [puts.length])
                  : '${hajj.name}: ${_aheadBehind(hajjStatus)}',
              figure: puts.fold<int>(0, (a, p) => a + p.balanceMinor),
              tone: hajjStatus?.isBehind == true ? c.warning : null,
              onTap: () => Routes.toPots(context),
            ),
            _PlanRow(
              icon: LucideIcons.sprout,
              title: context.tr(PlanStr.investments),
              status: terms.isEmpty ? tl('No term open. Mudaraba terms share profit by a stated ratio.') : tl('Matures {0}', [Dates.format(Ymd.parse(nextMaturity!.term!.maturityDate), lang)]),
              figure: terms.isEmpty ? null : termTotal,
              onTap: () => Routes.toInvestments(context),
            ),
          ]),
          Section(title: context.tr(PlanStr.financing), children: [
            _PlanRow(
              icon: overdue > 0 ? LucideIcons.triangleAlert : LucideIcons.house,
              title: tl('Your financing'),
              status: overdue > 0
                  ? tl('{0} instalment overdue. No late fee.', [overdue])
                  : (nextDue == null ? tl('No financing open.') : tl('Next instalment {0}: {1}', [Dates.short(nextDue.$1, lang), nextDue.$2])),
              tone: overdue > 0 ? c.error : null,
              onTap: () => Routes.toFinancingHub(context),
            ),
          ]),
          Section(title: context.tr(PlanStr.insights), children: [
            _PlanRow(icon: LucideIcons.chartColumn, title: context.tr(PlanStr.insightsSub), onTap: () => Routes.toInsights(context)),
          ]),
          const IllustrativeNote(),
        ]),
      ],
    );
  }

  static (Ymd, String)? _nextDue(List<Financing> fins) {
    (Ymd, String)? best;
    void consider(String date, String name) {
      final d = Ymd.parse(date);
      if (best == null || d.compareTo(best!.$1) < 0) best = (d, name);
    }

    for (final f in fins) {
      switch (f) {
        case Murabaha m:
          final r = m.nextRow;
          if (r != null) consider(r.dueDate, tl('Easy Payment Plan'));
        case DiminishingMusharaka d:
          consider(d.current.nextDueDate, tl('Home Finance'));
        case Ijara i:
          final r = i.schedule.where((x) => x.state != InstalmentState.paid).firstOrNull;
          if (r != null) consider(r.dueDate, tl('Vehicle lease'));
      }
    }
    return best;
  }

  static String _aheadBehind(PotStatus s) {
    if (s.deltaMinor == null || s.deltaMinor == 0) return tl('on plan.');
    return s.isAhead ? tl('ahead of plan by {0}.', [Money.formatWhole(s.deltaMinor!)]) : tl('behind plan by {0}.', [Money.formatWhole(-s.deltaMinor!)]);
  }
}

/// One destination: icon, name, one line of live status, and the sum if there is one.
class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.icon, required this.title, required this.onTap, this.status, this.figure, this.tone, this.semanticLabel});
  final IconData icon;
  final String title;
  final String? status, semanticLabel;
  final int? figure;
  final Color? tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListRow(
        title: title,
        subtitle: status,
        leading: ExcludeSemantics(child: Icon(icon, size: 22, color: tone ?? context.c.primary)),
        trailing: figure == null ? null : MoneyText(figure!, size: 16, showCode: false, weight: FontWeight.w600),
        chevron: figure == null,
        onTap: onTap,
        semanticLabel: semanticLabel ?? [title, ?status, if (figure != null) Money.spoken(figure!)].join('. '),
      );
}
