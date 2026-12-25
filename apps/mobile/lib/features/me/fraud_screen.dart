// SUSPECTED FRAUD: four steps in the order that limits harm, each one tap away. Plain words, no panic.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/button.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

class FraudScreen extends StatelessWidget {
  const FraudScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final hotline = context.repo.help.cardHotline;
    final steps = <(IconData, String, String, String, VoidCallback)>[
      (LucideIcons.snowflake, context.tr(MeStr.fraud1), context.tr(MeStr.fraud1b), context.tr(MeStr.fraudGo), () => Routes.toCards(context)),
      (LucideIcons.smartphone, context.tr(MeStr.fraud2), context.tr(MeStr.fraud2b), context.tr(MeStr.fraudGo), () => Routes.toDevices(context)),
      (LucideIcons.keyRound, context.tr(MeStr.fraud3), context.tr(MeStr.fraud3b), context.tr(MeStr.fraudGo), () => Routes.toSecurity(context)),
      (LucideIcons.phone, context.tr(MeStr.fraud4), context.tr(MeStr.fraud4b), context.tr(MeStr.fraudCall), () => copyWithToast(context, hotline, context.tr(MeStr.helpCopied))),
    ];
    return PageScaffold(
      title: context.tr(MeStr.fraudTitle),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr(MeStr.fraudLead), style: t.lead),
        const SizedBox(height: Sp.xl),
        for (final (i, s) in steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: Sp.xl),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ExcludeSemantics(child: Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle), child: Text('${i + 1}', style: t.money(18, w: FontWeight.w600, color: c.onPrimarySoft)))),
              const SizedBox(width: Sp.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text(s.$2, style: t.bodyStrong)),
                  const SizedBox(height: 2),
                  Text(s.$3, style: t.labelMuted),
                  const SizedBox(height: Sp.sm),
                  AmanaButton(label: s.$4, onPressed: s.$5, variant: i == 0 ? ButtonVariant.primary : ButtonVariant.secondary, icon: s.$1, expand: false, compact: true, semanticLabel: '${s.$2}. ${s.$4}'),
                  if (i == 3) Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(hotline, style: t.figure)),
                ]),
              ),
            ]),
          ),
        NoteBlock(warn: true, body: context.tr(MeStr.fraudNever)),
        Padding(padding: const EdgeInsets.only(top: Sp.md), child: Text(context.tr(MeStr.helpConceptNote), style: t.disclosure)),
        const SizedBox(height: Sp.xl),
      ]),
    );
  }
}
