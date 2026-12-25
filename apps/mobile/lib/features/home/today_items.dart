/// What needs attention today. Pure function over the repository snapshot (testable, no UI).
library;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/banking_repository.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/tr.dart';

enum TodayTone { overdue, attention, neutral }

class TodayItem {
  const TodayItem({required this.id, required this.tone, required this.icon, required this.title, required this.detail, required this.whenLabel, required this.whenDetail, required this.target, this.amount});
  final String id, title, detail, whenLabel, whenDetail;
  final TodayTone tone;
  /// The sum at stake, when there is one.
  final int? amount;
  final IconData icon;
  /// A symbolic target resolved by the screen (keeps this file free of navigation).
  final TodayTarget target;
  String get semantics => '$title. $detail. $whenLabel, $whenDetail';
  /// One line for the Home list: how urgent, and how much. The full explanation lives on the destination.
  String get brief => [whenDetail == 'days' ? whenLabel : whenDetail, if (amount != null) Money.format(amount!)].join(' · ');
}

class TodayTarget {
  const TodayTarget(this.kind, [this.id]);
  final String kind;
  final String? id;
}

String _rel(int days) => switch (days) { < 0 => (-days == 1 ? tl('1 day late') : tl('{0} days late', [-days])), 0 => tl('today'), 1 => tl('tomorrow'), _ => tl('in {0} days', [days]) };

List<TodayItem> buildTodayItems(BankingRepository repo) {
  final today = repo.today;
  final out = <TodayItem>[];

  for (final f in repo.financing.whereType<Murabaha>()) {
    final r = f.overdueRow;
    if (r != null) {
      final due = Ymd.parse(r.dueDate);
      out.add(TodayItem(
        id: 'overdue-${f.id}', tone: TodayTone.overdue, icon: LucideIcons.triangleAlert, title: tl('Instalment {0} is overdue', [r.no]),
        detail: tl('{0} · {1}. The standing instruction failed. No late fee.', [f.name, Money.format(r.amountMinor)]), whenLabel: Dates.short(due), whenDetail: _rel(today.daysUntil(due)),
        target: TodayTarget('murabaha', f.id), amount: r.amountMinor,
      ));
    }
  }

  final pending = repo.recentTransactions(limit: 20).where((t) => t.status == TxnStatus.pending).firstOrNull;
  if (pending != null) {
    out.add(TodayItem(
      id: 'pending-${pending.id}', tone: TodayTone.attention, icon: LucideIcons.hourglass, title: tl('{0} is waiting', [pending.description]),
      detail: tl('The receiving bank has not confirmed yet. {0} is on hold, not lost.', [Money.format(pending.amount.abs())]), whenLabel: tl('Pending'), whenDetail: pending.rail, target: TodayTarget('receipt', pending.id), amount: pending.amount.abs(),
    ));
  }

  for (final f in repo.financing.whereType<DiminishingMusharaka>()) {
    final due = Ymd.parse(f.current.nextDueDate);
    out.add(TodayItem(
      id: 'dm-${f.id}', tone: TodayTone.neutral, icon: LucideIcons.landmark, title: tl('{0}: instalment {1}', [f.name, f.current.nextDueNo]),
      detail: tl('{0} · rent {1} plus buy-out {2}', [Money.format(f.current.nextInstalmentMinor), Money.format(f.current.nextRentMinor), Money.format(f.current.nextBuyoutMinor)]), whenLabel: Dates.short(due), whenDetail: _rel(today.daysUntil(due)),
      target: TodayTarget('musharaka', f.id), amount: f.current.nextInstalmentMinor,
    ));
  }

  ({BillAccount b, Ymd due})? soonest;
  for (final b in repo.billAccounts) {
    var due = Ymd(today.y, today.m, b.dueDay);
    if (due.compareTo(today) < 0) due = due.addMonths(1);
    if (soonest == null || due.compareTo(soonest.due) < 0) soonest = (b: b, due: due);
  }
  if (soonest != null) {
    final b = soonest.b;
    out.add(TodayItem(
      id: 'bill-${b.id}', tone: TodayTone.neutral, icon: LucideIcons.receipt, title: tl('{0} bill due', [b.nickname]), detail: tl('{0} · usually {1}', [repo.biller(b.billerId).short, Money.format(b.typicalAmountMinor)]),
      whenLabel: Dates.short(soonest.due), whenDetail: _rel(today.daysUntil(soonest.due)), target: TodayTarget('bill', b.id), amount: b.typicalAmountMinor,
    ));
  }

  final z = repo.zakat;
  final zDate = HijriDate.nextOccurrence(z.zakatHijriMonth, z.zakatHijriDay, today);
  final zHijri = HijriDate.fromGregorian(zDate);
  out.add(TodayItem(
    id: 'zakat', tone: TodayTone.neutral, icon: LucideIcons.handHeart, title: tl('Zakat date: {0} {1}', [z.zakatLabel, zHijri.year]), detail: tl('About {0}. Review your wealth against the nisab (demo prices).', [Dates.format(zDate)]),
    whenLabel: Dates.short(zDate), whenDetail: _rel(today.daysUntil(zDate)), target: const TodayTarget('zakat'),
  ));

  final days = repo.calendar.daysToRamadan;
  out.add(TodayItem(
    id: 'ramadan', tone: TodayTone.neutral, icon: LucideIcons.moon, title: tl('Ramadan begins in {0} days', [days]), detail: tl('About {0}. Moon sighting can shift it by a day.', [Dates.format(Ymd.parse(repo.calendar.ramadanStartApprox))]),
    whenLabel: '$days', whenDetail: 'days', target: const TodayTarget('plan'),
  ));
  return out;
}
