// Receipt for one transaction. The printed-receipt surface may carry the Rosette (permitted place 4).
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/feedback.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/rosette.dart';
import '../../design/components/section_header.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/strings.dart';
import 'account_detail_screen.dart' show AmanaButtonLink;
import 'acc_strings.dart';
import 'receipt_text.dart';
import 'txn_ui.dart';
import '../../l10n/tr.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.txnId});
  final String txnId;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final txn = repo.transaction(txnId);
    if (txn == null) {
      return PageScaffold(title: context.tr(AStr.receipt), child: ErrorState(title: tl('Receipt not found'), body: tl('This transaction is not in your history any more.'), onRetry: () => Navigator.of(context).maybePop()));
    }
    final acc = repo.account(txn.accountId);
    final rail = railWord(repo, txn.rail);
    final why = statusExplanation(txn, repo);
    final d = Ymd.parse(txn.valueDate);
    final credit = txn.amount > 0;
    final ok = txn.status == TxnStatus.completed;
    final (tone, toneSoft, toneIcon) = switch (txn.status) {
      TxnStatus.completed => (credit ? c.profit : c.onPrimarySoft, credit ? c.profitSoft : c.primarySoft, LucideIcons.check),
      TxnStatus.pending => (c.warning, c.warningSoft, LucideIcons.hourglass),
      TxnStatus.held => (c.warning, c.warningSoft, LucideIcons.lock),
      TxnStatus.failed => (c.error, c.errorSoft, LucideIcons.x),
    };
    final parent = txn.meta.parentTxnId == null ? null : repo.transaction(txn.meta.parentTxnId!);
    final pair = txn.meta.counterTxnId == null ? null : repo.transaction(txn.meta.counterTxnId!);
    final text = receiptText(txn, accountName: acc.name, accountMasked: acc.maskedNumber, railName: rail, explanation: why);
    return PageScaffold(
      title: context.tr(AStr.receipt),
      slivers: gutter(grouped([
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Sp.sm),
            child: Container(
              decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rLg, border: Border.all(color: c.line)),
              child: ClipRRect(
                borderRadius: Rad.rLg,
                child: RosetteBackdrop(
                  place: RosettePlace.receipt, opacity: 0.06, tile: 40, fadeBottom: true,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xl, Sp.lg, Sp.lg),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(width: 32, height: 32, decoration: BoxDecoration(color: toneSoft, shape: BoxShape.circle), child: Icon(toneIcon, size: 16, color: tone)),
                        const SizedBox(width: Sp.sm),
                        Expanded(child: Semantics(header: true, child: Text('${statusWord(context, txn.status)} \u00b7 ${credit ? context.tr(Str.credit) : context.tr(Str.debit)}', style: t.label.copyWith(color: tone, fontWeight: FontWeight.w600)))),
                      ]),
                      const SizedBox(height: Sp.lg),
                      Text(txn.description, style: t.h3, maxLines: 4, overflow: TextOverflow.ellipsis),
                      if (txn.counterparty != null)
                        Text('${credit ? 'From' : 'To'} ${txn.counterparty!.name}${txn.counterparty!.bank == null ? '' : ' \u00b7 ${txn.counterparty!.bank}'}', style: t.labelMuted),
                      const SizedBox(height: Sp.md),
                      FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: MoneyText(txn.amount, size: 44, weight: FontWeight.w600, signed: true, color: ok ? (credit ? c.profit : c.ink) : c.muted, settle: true)),
                      const SizedBox(height: Sp.xs),
                      Text('${Dates.format(d, context.lang)} \u00b7 ${Dates.time(txn.postedAt)}  \u00b7  \u2248 ${HijriDate.fromGregorian(d).format()}', style: t.labelMuted),
                      if (why != null)
                        Padding(padding: const EdgeInsets.only(top: Sp.lg), child: AmanaBanner(
                          kind: txn.status == TxnStatus.failed ? BannerKind.error : BannerKind.warning,
                          title: switch (txn.status) { TxnStatus.pending => tl('Not posted yet'), TxnStatus.held => tl('A hold, not a charge'), _ => tl('This did not go through') },
                          text: why,
                        )),
                      const SizedBox(height: Sp.md),
                      KeyValue(tl('Reference'), null, trailing: null, valueWidget: _Reference(txn.reference)),
                      KeyValue(tl('Account'), '${acc.name} ${acc.maskedNumber}'),
                      KeyValue(tl('Rail'), rail),
                      KeyValue(tl('Category'), categoryWord(txn.category)),
                      if (txn.meta.purpose != null) KeyValue(tl('Purpose'), txn.meta.purpose),
                      if (txn.meta.merchant != null) KeyValue(tl('Merchant'), '${txn.meta.merchant!.name}, ${txn.meta.merchant!.city}'),
                      if (txn.meta.instalmentNo != null) KeyValue(tl('Instalment'), '#${txn.meta.instalmentNo}'),
                      KeyValue(tl('Value date'), Dates.format(d, context.lang)),
                      KeyValue(tl('Balance after'), ok ? Money.format(txn.balanceAfter!) : tl('Not posted yet'), divider: false),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Sp.lg),
            child: Column(children: [
              AmanaButton(label: context.tr(AStr.copyReceipt), icon: LucideIcons.copy, onPressed: () => copyText(context, text)),
              const SizedBox(height: Sp.sm),
              Text(tl('Sharing as an image needs a share plugin that this concept does not add, so the receipt is copied as plain text.'), style: t.caption),
            ]),
          ),
        ),
        if (parent != null || pair != null) ...[
          SliverToBoxAdapter(child: SectionHeader(parent != null ? tl('Fee for') : tl('Other side of this move'))),
          SliverToBoxAdapter(
            child: TxnTile(txn: (parent ?? pair)!, last: true),
          ),
        ],
        if (txn.category == 'financing' && txn.meta.financingId != null)
          SliverToBoxAdapter(child: AmanaButtonLink(label: tl('Open this financing'), onTap: () => Routes.toFinancing(context, repo.financingById(txn.meta.financingId!)))),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.only(top: Sp.lg, bottom: Sp.xl), child: Text(context.tr(Str.unofficial), style: t.disclosure))),
      ])),
    );
  }
}

class _Reference extends StatelessWidget {
  const _Reference(this.ref);
  final String ref;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tappable(
      onTap: () => copyText(context, ref), semanticLabel: tl('Reference {0}. Copy', [ref]), excludeSemantics: true, radius: Rad.sm, minSize: kTap,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text(ref, style: context.t.mono.copyWith(color: c.ink), textAlign: TextAlign.end)),
        const SizedBox(width: Sp.sm),
        Icon(LucideIcons.copy, size: 16, color: c.primary),
      ]),
    );
  }
}
