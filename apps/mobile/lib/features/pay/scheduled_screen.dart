// Scheduled and recurring payments: what runs next (Gregorian and approximate Hijri), pause, resume, cancel, change amount.
// Financing instalments are listed but managed on their own screens.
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
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import 'pay_widgets.dart';
import '../../l10n/tr.dart';

class ScheduledScreen extends StatefulWidget {
  const ScheduledScreen({super.key});
  @override
  State<ScheduledScreen> createState() => _ScheduledScreenState();
}

class _ScheduledScreenState extends State<ScheduledScreen> {
  String _who(BankingRepository r, Scheduled s) {
    try {
      return switch (s.toType) {
        'payee' => r.payee(s.toId).displayName,
        'account' => r.account(s.toId).name,
        'pot' => r.pot(s.toId).name,
        'financing' => r.financingById(s.toId).name,
        'billAccount' => r.billAccounts.firstWhere((b) => b.id == s.toId).nickname,
        _ => s.toId,
      };
    } catch (_) {
      return tl('Removed recipient');
    }
  }

  IconData _icon(Scheduled s) => switch (s.toType) {
        'payee' => LucideIcons.user,
        'account' => LucideIcons.arrowLeftRight,
        'pot' => LucideIcons.piggyBank,
        'financing' => LucideIcons.landmark,
        'billAccount' => LucideIcons.receipt,
        _ => LucideIcons.calendarClock,
      };

  Future<void> _open(Scheduled s) async {
    final repo = context.repo;
    final act = await showAmanaSheet<String>(context, semanticLabel: s.name, builder: (ctx) => _Detail(s: s, who: _who(repo, s), from: repo.account(s.fromAccountId).name));
    if (!mounted || act == null) return;
    try {
      switch (act) {
        case 'pause':
        case 'resume':
          await repo.setScheduledActive(s.id, act == 'resume');
          if (mounted) AmanaToast.show(context, act == 'resume' ? tl('{0} resumed', [s.name]) : tl('{0} paused. Nothing will run until you resume it.', [s.name]), kind: BannerKind.success);
        case 'cancel':
          final ok = await confirmDestructive(context, title: tl('Cancel {0}?', [s.name]), body: tl('It will not run again, and it cannot be brought back. Past payments stay in your history. You can pause instead.'), confirmLabel: tl('Cancel it'));
          if (ok) {
            await repo.cancelScheduled(s.id);
            if (mounted) AmanaToast.show(context, tl('{0} cancelled', [s.name]), kind: BannerKind.success);
          }
        case 'amount':
          final v = await showAmanaSheet<int>(context, semanticLabel: tl('Change amount'), builder: (_) => _AmountSheet(s: s));
          if (v != null) {
            await repo.updateScheduledAmount(s.id, v);
            if (mounted) AmanaToast.show(context, tl('Amount is now {0}', [Money.format(v)]), kind: BannerKind.success);
          }
        case 'financing':
          Routes.toFinancingHub(context);
      }
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final all = [...repo.scheduled]..sort((a, b) => a.nextRunOn.compareTo(b.nextRunOn));
        final active = all.where((s) => s.active).toList(), paused = all.where((s) => !s.active).toList();
        Widget row(Scheduled s, bool last) {
          final d = Ymd.parse(s.nextRunOn);
          final days = repo.today.daysUntil(d);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.gutter),
            child: ListRow(
              title: s.name, leading: Monogram(s.name, icon: _icon(s), size: 44), divider: !last, minHeight: 76, onTap: () => _open(s), chevron: false,
              subtitle: s.active ? tl('Next {0}{1}', [dateShort(d), days <= 7 ? ' · ${days == 1 ? tl('tomorrow') : tl('in {0} days', [days])}' : '']) : tl('Paused'),
              extra: Padding(padding: const EdgeInsets.only(top: 2), child: Text(tl('{0} · from {1}', [_who(repo, s), repo.account(s.fromAccountId).name]), style: t.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
              semanticLabel: '${s.name}, ${Money.spoken(s.amountMinor)}${s.amountIsVariable ? ', amount varies' : ''}, to ${_who(repo, s)}, ${s.active ? 'next run ${Dates.format(d)}, about ${HijriDate.fromGregorian(d).formatShort()}' : 'paused'}',
              trailing: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${s.amountIsVariable ? '~' : ''}${Money.formatWhole(s.amountMinor)}', style: t.figure),
                Text(s.active ? '\u2248 ${HijriDate.fromGregorian(d).formatShort().replaceAll(RegExp(r' \d{4}$'), '')}' : tl('On hold'), style: t.caption),
              ]),
            ),
          );
        }

        return PayPage(
          title: tl('Scheduled'),
          subtitle: tl('{0} running · {1} paused', [active.length, paused.length]),
          bar: AmanaButton(label: tl('New monthly payment'), icon: LucideIcons.repeat, variant: ButtonVariant.secondary, onPressed: () => Routes.toTransfer(context)),
          slivers: [
            if (all.isEmpty)
              gutter(EmptyState(title: tl('Nothing scheduled'), body: tl('Set up rent, a top-up or a monthly gift once, and it runs by itself. You can pause it any time.'), icon: LucideIcons.calendarClock, actionLabel: tl('New monthly payment'), onAction: () => Routes.toTransfer(context))),
            if (active.isNotEmpty) ...[
              gutter(SectionHeader(tl('Running'), padding: const EdgeInsets.fromLTRB(0, Sp.md, 0, Sp.xs))),
              GroupSliver(sliver: SliverList.builder(itemCount: active.length, itemBuilder: (_, i) => row(active[i], i == active.length - 1))),
            ],
            if (paused.isNotEmpty) ...[
              gutter(SectionHeader(tl('Paused'), padding: const EdgeInsets.fromLTRB(0, Sp.xl, 0, Sp.xs))),
              GroupSliver(sliver: SliverList.builder(itemCount: paused.length, itemBuilder: (_, i) => row(paused[i], i == paused.length - 1))),
            ],
            gutter(Disclosure(tl('Hijri dates are approximate (tabular calendar) and can differ from a sighted-moon date by a day. Amounts marked ~ vary each month.'), padding: EdgeInsets.only(top: Sp.xl, bottom: Sp.xxl, left: 0)), bottom: 0),
          ],
        );
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.s, required this.who, required this.from});
  final Scheduled s;
  final String who, from;
  @override
  Widget build(BuildContext context) {
    final d = Ymd.parse(s.nextRunOn);
    final financing = s.kind == 'financing';
    return SheetScaffold(
      title: s.name,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(bottom: Sp.sm), child: MoneyText(s.amountMinor, size: 36, weight: FontWeight.w600, direction: 'debit', hidden: false)),
        if (s.amountIsVariable) Text(tl('This amount changes each month. The figure shown is the latest.'), style: context.t.labelMuted),
        FactRow('To', who),
        FactRow(tl('From'), from),
        FactRow(tl('Repeats'), tl('Monthly on day {0}', [s.dayOfMonth])),
        FactRow(s.active ? tl('Next run') : tl('Would run'), '${dateShort(d)} ${d.y}', detail: '\u2248 ${HijriDate.fromGregorian(d).format()}'),
        if (s.lastRun != null) FactRow(tl('Last run'), '${Dates.format(Ymd.parse(s.lastRun!.date))} · ${s.lastRun!.status.name}'),
        if (s.note != null) FactRow(tl('Note'), s.note!, divider: false),
        const SizedBox(height: Sp.lg),
        if (financing) ...[
          AmanaBanner(kind: BannerKind.info, text: tl('Financing instalments are managed with the financing itself, so the schedule and the amount stay in step.')),
          const SizedBox(height: Sp.md),
          AmanaButton(label: tl('Open financing'), onPressed: () => Navigator.of(context).pop('financing')),
        ] else ...[
          AmanaButton(label: s.active ? tl('Pause') : tl('Resume'), icon: s.active ? LucideIcons.pause : LucideIcons.play, onPressed: () => Navigator.of(context).pop(s.active ? 'pause' : 'resume')),
          const SizedBox(height: Sp.sm),
          Row(children: [
            if (!s.amountIsVariable) ...[Expanded(child: AmanaButton(label: tl('Change amount'), variant: ButtonVariant.secondary, compact: true, onPressed: () => Navigator.of(context).pop('amount'))), const SizedBox(width: Sp.md)],
            Expanded(child: AmanaButton(label: tl('Cancel it'), variant: ButtonVariant.destructive, compact: true, onPressed: () => Navigator.of(context).pop('cancel'))),
          ]),
        ],
      ]),
    );
  }
}

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({required this.s});
  final Scheduled s;
  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final _c = TextEditingController(text: (widget.s.amountMinor / 100).toStringAsFixed(2));
  String? _err;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: tl('Change amount'),
      footer: AmanaButton(label: tl('Save'), onPressed: () {
        final v = Money.parse(_c.text);
        if (v == null || v <= 0) return setState(() => _err = tl('Enter an amount above zero.'));
        Navigator.of(context).pop(v);
      }),
      child: AmountField(label: tl('New monthly amount'), controller: _c, error: _err, autofocus: true),
    );
  }
}
