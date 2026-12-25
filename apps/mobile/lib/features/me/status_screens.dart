// STATUS SCREENS: offline, session expired, and not found. One layout so they feel like one family.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../design/components/button.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/rosette.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';

enum StatusKind { offline, expired, notFound }

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key, required this.kind});
  final StatusKind kind;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final (icon, title, body) = switch (kind) {
      StatusKind.offline => (LucideIcons.wifiOff, MeStr.offlineTitle, MeStr.offlineBody),
      StatusKind.expired => (LucideIcons.timer, MeStr.expiredTitle, MeStr.expiredBody),
      StatusKind.notFound => (LucideIcons.compass, MeStr.notFoundTitle, MeStr.notFoundBody),
    };
    final canPop = Navigator.of(context).canPop();
    return PageScaffold(
      title: context.tr(title),
      largeTitle: false,
      showBack: canPop,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: Sp.lg),
        SizedBox(
          width: 112, height: 112,
          child: ClipRRect(
            borderRadius: Rad.rXl,
            child: RosetteBackdrop(place: RosettePlace.emptyState, opacity: 0.1, tile: 28, child: Center(child: Container(width: 52, height: 52, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle), child: Icon(icon, size: 24, color: c.onPrimarySoft)))),
          ),
        ),
        const SizedBox(height: Sp.xl),
        Text(context.tr(body), style: t.lead),
        const SizedBox(height: Sp.xl),
        if (kind == StatusKind.offline) AmanaButton(label: context.tr(Str.retry), icon: LucideIcons.refreshCw, onPressed: () { context.repo.sim.offline = false; if (canPop) Navigator.of(context).maybePop(); })
        else if (kind == StatusKind.expired) AmanaButton(label: context.tr(MeStr.signInAgain), onPressed: () => context.app.signOut())
        else AmanaButton(label: context.tr(canPop ? Str.back : MeStr.goHome), onPressed: () { if (canPop) { Navigator.of(context).maybePop(); } else { context.app.goToRoom(0); } }),
        if (kind == StatusKind.notFound && canPop) ...[
          const SizedBox(height: Sp.sm),
          AmanaButton(label: context.tr(MeStr.goHome), variant: ButtonVariant.quiet, onPressed: () { Navigator.of(context).popUntil((r) => r.isFirst); context.app.goToRoom(0); }),
        ],
        const SizedBox(height: Sp.lg),
        Text(context.tr(Str.unofficial), style: t.disclosure),
      ]),
    );
  }
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});
  @override
  Widget build(BuildContext context) => const StatusScreen(kind: StatusKind.notFound);
}
