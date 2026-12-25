library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../theme.dart';
import '../tokens.dart';
import 'sheet.dart';
import 'tappable.dart';

/// "Every figure says what it is held as." Tapping opens the two-sentence explainer in the current language.
class ContractChip extends StatelessWidget {
  const ContractChip(this.contract, {super.key, this.dense = false});
  final Contract contract;
  /// Dense chips keep a 44 px hit height only on the horizontal axis padding; use inside tall rows.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final name = context.tr(contract.name);
    return Tappable(
      onTap: () => showContractSheet(context, contract),
      semanticLabel: '$name. ${context.tr(Str.whatThisMeans)}',
      semanticHint: 'Opens a short explanation',
      excludeSemantics: true,
      minSize: dense ? 32 : kTap,
      radius: Rad.pill,
      // A quiet word with an info mark: it explains, it does not compete with the figures.
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(name, style: context.t.captionStrong.copyWith(color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 4),
          Icon(LucideIcons.info, size: 12, color: c.muted),
        ]),
      ),
    );
  }
}

/// Row of chips for an account/pot/financing.
class ContractChips extends StatelessWidget {
  const ContractChips({super.key, required this.contracts, this.dense = false});
  final List<Contract> contracts;
  final bool dense;
  @override
  Widget build(BuildContext context) => Wrap(spacing: Sp.md, runSpacing: 0, children: [for (final c in contracts) ContractChip(c, dense: dense)]);
}

Future<void> showContractSheet(BuildContext context, Contract contract) {
  return showAmanaSheet<void>(
    context,
    semanticLabel: contract.name.of(context.lang),
    builder: (ctx) {
      final c = ctx.c;
      final t = ctx.t;
      return SheetScaffold(
        title: ctx.tr(contract.name),
        footer: Text(ctx.tr(Str.illustrative), style: t.disclosure),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ctx.tr(Str.heldAs).toUpperCase(), style: t.captionStrong.copyWith(color: c.muted)),
          const SizedBox(height: Sp.xs),
          Text(ctx.tr(contract.meaning), style: t.lead),
          const SizedBox(height: Sp.lg),
          Text(ctx.tr(contract.explainer), style: t.body),
          const SizedBox(height: Sp.lg),
          Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [for (final a in contract.appliesTo) Container(padding: const EdgeInsets.symmetric(horizontal: Sp.sm, vertical: 2), decoration: BoxDecoration(border: Border.all(color: c.line), borderRadius: Rad.rPill), child: Text(a, style: t.caption))]),
        ]),
      );
    },
  );
}
