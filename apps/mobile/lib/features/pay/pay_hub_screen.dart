// Pay tab: what is free to spend, the four ways to pay, who you pay often, and the three things you manage.
// Scheduled payments and limits keep their own screens instead of being repeated here.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/list_row.dart';
import '../../design/components/money_text.dart';
import '../../design/components/group.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../l10n/strings_me.dart';
import 'pay_widgets.dart';
import '../../l10n/tr.dart';

class PayHubScreen extends StatelessWidget {
  const PayHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final free = repo.accounts.where((a) => !a.isTerm).fold<int>(0, (s, a) => s + a.freeToSpendMinor);
    Widget row(IconData icon, String title, String hint, VoidCallback go) =>
        ListRow(title: title, subtitle: hint, leading: ExcludeSemantics(child: Icon(icon, size: 22, color: c.primary)), onTap: go, chevron: true, semanticLabel: '$title. $hint');
    final recents = <Payee>[];
    for (final tx in repo.recentTransactions(limit: 120)) {
      final id = tx.meta.payeeId;
      final p = id == null ? null : repo.payees.where((x) => x.id == id).firstOrNull;
      if (p != null && !recents.contains(p)) recents.add(p);
      if (recents.length == 4) break;
    }
    return PayPage(
      title: tl('Pay'),
      showBack: false,
      slivers: [
        gutter(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Sp.xs),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tl('Free to spend now'), style: t.labelMuted),
                const SizedBox(height: 2),
                MoneyText(free, size: 34, weight: FontWeight.w600),
              ]),
            ),
            Section(children: [
              row(LucideIcons.send, tl('Send'), tl('To a person or another bank'), () => Routes.toTransfer(context)),
              row(LucideIcons.arrowLeftRight, tl('Own accounts'), tl('Between accounts and into pots'), () => Routes.toTransfer(context, args: const TransferArgs(kind: TransferKind.own))),
              row(LucideIcons.receipt, tl('Pay a bill'), tl('Electricity, water, phone'), () => Routes.toBills(context)),
              row(LucideIcons.scanLine, tl('Scan'), tl('LANKAQR at a shop'), () => Routes.toQrScan(context)),
            ]),
            if (recents.isNotEmpty)
              Section(title: tl('Pay again'), children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.lg),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final p in recents)
                      Expanded(
                        child: Tappable(
                          onTap: () => Routes.toTransfer(context, args: TransferArgs(payeeId: p.id)), semanticLabel: tl('Send to {0}', [p.displayName]), excludeSemantics: true, radius: Rad.md, minSize: 72,
                          child: SizedBox(width: double.infinity, child: Column(children: [
                            Monogram(p.name, size: 48),
                            const SizedBox(height: Sp.sm),
                            Text(p.displayName, style: t.caption.copyWith(color: c.ink), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                          ])),
                        ),
                      ),
                    for (var i = recents.length; i < 4; i++) const Expanded(child: SizedBox()),
                  ]),
                ),
              ]),
            Section(children: [
              row(LucideIcons.calendarClock, tl('Scheduled'), tl('{0} running · {1} paused', [repo.scheduled.where((s) => s.active).length, repo.scheduled.where((s) => !s.active).length]), () => Routes.toScheduled(context)),
              row(LucideIcons.users, tl('Payees'), tl('{0} saved', [repo.payees.length]), () => Routes.toPayees(context)),
              row(LucideIcons.gauge, context.tr(MeStr.limits), context.tr(MeStr.limitsHint), () => Routes.toLimits(context)),
            ]),
          ]),
        ),
      ],
    );
  }
}
