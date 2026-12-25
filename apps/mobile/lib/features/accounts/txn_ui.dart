/// Shared pieces of the Accounts room: category/rail words, plain-language status explanations,
/// the ledger row, filter chips and key/value rows. No money maths here.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/feedback.dart';
import '../../design/components/list_row.dart';
import '../../design/components/money_text.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/strings.dart';
import 'acc_strings.dart';
import '../../l10n/tr.dart';

/// PageScaffold slivers are not padded; give each the standard gutter.
List<Widget> gutter(List<Widget> slivers) => [for (final s in slivers) SliverPadding(padding: EdgeInsets.symmetric(horizontal: Sp.gutter), sliver: s)];

Map<String, String> get categoryWords => <String, String>{
  'income': tl('Income'), 'groceries': tl('Groceries'), 'bills': tl('Bills'), 'health': tl('Health'), 'transport': tl('Transport'), 'education': tl('Education'), 'financing': tl('Financing'),
  'giving': tl('Giving'), 'transfer': tl('Transfers'), 'dining': tl('Dining'), 'shopping': tl('Shopping'), 'cash': tl('Cash'), 'savings': tl('Savings'), 'fees': tl('Fees'), 'profit': tl('Profit'),
};

String categoryWord(String id) => categoryWords[id] ?? '${id[0].toUpperCase()}${id.substring(1)}';

String railWord(BankingRepository repo, String id) {
  for (final r in repo.rails) {
    if (r.id == id) return r.name;
  }
  return id;
}

String statusWord(BuildContext context, TxnStatus s) => switch (s) {
      TxnStatus.completed => context.tr(AStr.completed),
      TxnStatus.pending => context.tr(AStr.pending),
      TxnStatus.held => context.tr(AStr.onHold),
      TxnStatus.failed => context.tr(AStr.failed),
    };

/// What a pending / held / failed row means, in plain language. Null for completed rows.
String? statusExplanation(Transaction t, BankingRepository repo) {
  switch (t.status) {
    case TxnStatus.completed:
      return null;
    case TxnStatus.pending:
      final base = t.rail == 'CARD_POS'
          ? tl('A shop has asked your card for this amount. It is set aside from what you can spend, and it posts to your balance when the shop settles, usually in 1 to 3 days.')
          : tl('Authorised and on its way. The amount is already set aside from what you can spend, but your balance only changes when the other side confirms.');
      final note = t.meta.note;
      return (t.rail != 'CARD_POS' && note != null) ? tl('Authorised and on its way. {0}', [note]) : base;
    case TxnStatus.held:
      final exp = t.meta.holdExpiresAt;
      final until = exp == null ? '' : tl(' If the shop does not complete it, it lets go by itself on {0} at {1}.', [Dates.format(Ymd.parse(exp)), Dates.time(exp)]);
      return tl('A hold, not a charge. The shop reserved this amount (a pre-authorisation) so it cannot be spent twice. The final amount replaces it when the shop settles.{0}', [until]);
    case TxnStatus.failed:
      return tl('This did not go through, so nothing was taken. {0}', [t.meta.failureReason ?? '']).trim();
  }
}

/// Words for the semantics label of a row.
String txnSemantics(BuildContext context, Transaction t, BankingRepository repo) {
  final hidden = context.hideBalances;
  final amt = hidden ? tl('amount hidden') : Money.spoken(t.amount.abs());
  final st = t.status == TxnStatus.completed ? '' : ', ${statusWord(context, t.status).toLowerCase()}';
  return '${t.description}, ${t.directionWord} $amt$st, ${Dates.format(Ymd.parse(t.valueDate), context.lang)}';
}

IconData txnIcon(Transaction t) {
  if (t.status == TxnStatus.failed) return LucideIcons.x;
  if (t.status == TxnStatus.pending) return LucideIcons.hourglass;
  if (t.status == TxnStatus.held) return LucideIcons.lock;
  return t.amount > 0 ? LucideIcons.arrowDownLeft : LucideIcons.arrowUpRight;
}

/// One ledger row. Tap opens the receipt; long-press opens quick actions via [onLongPress].
class TxnTile extends StatelessWidget {
  const TxnTile({super.key, required this.txn, this.last = false, this.showAccount = false, this.onLongPress});
  final Transaction txn;
  final bool last, showAccount;
  final void Function(Transaction t)? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final repo = context.repo;
    final ok = txn.status == TxnStatus.completed;
    final credit = txn.amount > 0;
    final who = txn.counterparty?.name;
    final sub = [
      if (who != null && who != txn.description) who,
      Dates.time(txn.postedAt),
      if (showAccount) repo.account(txn.accountId).name,
    ].join(' \u00b7 ');
    final color = !ok ? c.muted : (credit ? c.profit : c.ink);
    final word = credit ? context.tr(Str.credit) : context.tr(Str.debit);
    final row = ListRow(
      title: txn.description,
      titleMaxLines: 1,
      subtitle: sub,
      trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
        MoneyText(txn.amount, size: 16, showCode: false, signed: true, color: color, weight: FontWeight.w600),
        Text(ok ? word : '$word \u00b7 ${statusWord(context, txn.status).toLowerCase()}', style: t.caption),
      ]),
      onTap: () => Routes.toReceipt(context, txn.id),
      divider: !last,
      minHeight: 60,
      semanticLabel: txnSemantics(context, txn, repo),
    );
    if (onLongPress == null) return row;
    return GestureDetector(behavior: HitTestBehavior.translucent, onLongPress: () { Haptics.light(); onLongPress!(txn); }, child: row);
  }
}

/// Day group header text, e.g. `TODAY` or `WED 23 DEC`.
class DayHeaderText extends StatelessWidget {
  const DayHeaderText(this.valueDate, this.today, {super.key});
  final String valueDate;
  final Ymd today;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = Ymd.parse(valueDate);
    final label = d == today ? tl('Today') : Dates.dayLabel(d, today, context.lang);
    return Semantics(header: true, child: Text(label.toUpperCase(), style: context.t.captionStrong.copyWith(color: c.muted, letterSpacing: 0.8)));
  }
}

/// A selectable chip, 44 px tall, with a check when on (not colour alone).
class ChoiceChipX extends StatelessWidget {
  const ChoiceChipX({super.key, required this.label, required this.selected, required this.onTap, this.semanticLabel});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tappable(
      onTap: () { Haptics.tick(); onTap(); },
      selected: selected,
      semanticLabel: semanticLabel ?? label,
      excludeSemantics: true,
      radius: Rad.pill,
      minSize: kTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: Sp.md, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.primarySoft : Colors.transparent,
          borderRadius: Rad.rPill,
          border: Border.all(color: selected ? c.primary : c.outline, width: selected ? 1.5 : 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (selected) ...[Icon(LucideIcons.check, size: 14, color: c.onPrimarySoft), const SizedBox(width: 4)],
          Flexible(child: Text(label, style: context.t.label.copyWith(color: selected ? c.onPrimarySoft : c.ink), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      ),
    );
  }
}

/// `Label ........ value` row used on receipts, documents and the working view.
class KeyValue extends StatelessWidget {
  const KeyValue(this.k, this.v, {super.key, this.mono = false, this.strong = false, this.trailing, this.valueWidget, this.divider = true});
  final String k;
  final String? v;
  final Widget? valueWidget, trailing;
  final bool mono, strong, divider;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final value = valueWidget ?? Text(v ?? '', textAlign: TextAlign.end, style: mono ? t.mono.copyWith(color: c.ink) : (strong ? t.bodyStrong : t.body));
    return Semantics(
      container: true, label: v == null ? null : '$k: $v',
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: Sp.md),
        decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: c.line)) : null),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: ExcludeSemantics(child: Text(k, style: t.labelMuted))),
          const SizedBox(width: Sp.md),
          Expanded(flex: 6, child: Align(alignment: AlignmentDirectional.centerEnd, child: ExcludeSemantics(excluding: v != null, child: value))),
          ?trailing,
        ]),
      ),
    );
  }
}

Future<void> copyText(BuildContext context, String text, {String? message}) async {
  await Clipboard.setData(ClipboardData(text: text));
  Haptics.tick();
  if (context.mounted) AmanaToast.show(context, message ?? context.tr(AStr.copied), kind: BannerKind.success);
}

/// A skeleton block for a screen while data loads.
class LedgerSkeleton extends StatelessWidget {
  const LedgerSkeleton({super.key, this.rows = 7});
  final int rows;
  @override
  Widget build(BuildContext context) => Column(children: [for (var i = 0; i < rows; i++) const SkeletonRow(leading: true)]);
}
