// Investment detail: ratio as a Share Bar, announced past rates (never forward-looking), a labelled
// maturity preview, early-withdrawal explanation and renewal choice.
import 'package:flutter/material.dart';

import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import 'investments_screen.dart';
import 'plan_charts.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class InvestmentDetailScreen extends StatelessWidget {
  const InvestmentDetailScreen({super.key, required this.accountId});
  final String accountId;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final Account a;
    try {
      a = repo.account(accountId);
    } on StateError {
      return missing(context, tl('Investment'));
    }
    final term = a.term;
    if (term == null) return missing(context, tl('Investment'));
    final c = context.c;
    final t = context.t;
    final lang = context.lang;
    final today = repo.today;
    final maturity = Ymd.parse(term.maturityDate), opened = Ymd.parse(term.openedOn);
    final total = opened.daysUntil(maturity);
    final done = opened.daysUntil(today).clamp(0, total);
    final left = today.daysUntil(maturity);
    final past = term.announcedRatesPast.isEmpty ? <AnnouncedRatePast>[] : term.announcedRatesPast.reversed.take(6).toList().reversed.toList();
    final last = past.isEmpty ? null : past.last;
    // The announced rate on a term is already the customer's share, so the preview is principal x rate x time.
    final preview = last == null ? null : roundHalfUp(term.principalMinor * last.annualisedRateBps * term.tenorMonths, 10000 * 12);

    return PlanPage(
      title: tl('{0}-month term', [term.tenorMonths]),
      subtitle: a.name,
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(tl('Principal'), style: t.body.copyWith(color: c.muted)),
          MoneyText(term.principalMinor, size: 44, weight: FontWeight.w600),
          SizedBox(height: Sp.sm),
          Wrap(spacing: Sp.sm, children: [for (final id in a.contractIds) ContractChip(repo.contract(id), dense: true)]),
          SizedBox(height: Sp.lg),
          ShareBar(customerBps: term.customerPct * 100, financingTrack: true, height: 16, semanticLabel: tl('Profit sharing: you {0} percent, Amãna {1} percent', [term.customerPct, term.bankPct])),
          SizedBox(height: Sp.xs),
          Text(tl('The ratio was fixed on the day you opened this term (demo).'), style: t.caption),

          SectionHeader(tl('Time')),
          Semantics(
            label: tl('Term {0} percent elapsed, matures in {1} days', [(done * 100 / total).round(), left]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FractionBar(fraction: total == 0 ? 1 : done / total, height: 8),
              SizedBox(height: Sp.sm),
              Text(tl('Opened {0} · matures {1} · {2}', [Dates.format(opened, lang), Dates.format(maturity, lang), left > 0 ? '$left days to go' : 'matured']), style: t.labelMuted),
            ]),
          ),
          FigureRow(tl('Certificate'), text: term.certificateNo),
          FigureRow(tl('Profit paid'), text: term.profitPayout == 'at_maturity' ? tl('At maturity') : tl('Monthly')),
          ToggleRow(
            title: tl('Renew at maturity'), subtitle: term.autoRenew ? tl('Renews for another {0} months at the ratio then published.', [term.tenorMonths]) : tl('The principal returns to your account on the day.'), value: term.autoRenew,
            onChanged: (v) => guarded(context, () => repo.setTermAutoRenew(a.id, v)), divider: false,
          ),

          SectionHeader(tl('Announced profit rates')),
          if (past.isEmpty)
            Text(tl('No profit has been announced for this term yet. Amãna announces profit after each period.'), style: t.body)
          else ...[
            MiniColumns(
              labels: [for (final p in past) Dates.monthName(int.parse(p.month.substring(5)), lang)], values: [for (final p in past) p.annualisedRateBps],
              semanticLabel: tl('Announced annualised rates, past six months: {0}', [[for (final p in past) '${Dates.monthYear(p.month)} ${(p.annualisedRateBps / 100).toStringAsFixed(2)} percent'].join(', ')]),
            ),
            SizedBox(height: Sp.sm),
            Text(tl('Percent a year, your share, announced for {0}-month terms. These are what was announced in the past, not what comes next.', [term.tenorMonths]), style: t.labelMuted),
          ],
          SizedBox(height: Sp.sm),
          AmanaBanner(text: tl('{0} Past announcements do not predict the next one.', [kAnnouncedNotGuaranteed]), kind: BannerKind.info),

          if (preview != null) ...[
            SectionHeader(tl('Maturity preview')),
            FigureRow(tl('Illustrative profit at maturity'), minor: preview, note: tl('Principal x last announced rate ({0} %, {1}) x {2} months / 12.', [(last!.annualisedRateBps / 100).toStringAsFixed(2), Dates.monthYear(last.month, lang), term.tenorMonths]), divider: false),
            SizedBox(height: Sp.xs),
            Text(term.indicativeNote, style: t.labelMuted),
          ],

          SectionHeader(tl('If you withdraw early')),
          Text(term.earlyWithdrawalText, style: t.body),
          const IllustrativeNote(),
        ])),
      ],
    );
  }
}
