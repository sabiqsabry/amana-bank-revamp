// ME tab: who you are, what needs a look, then four short groups of doors. Titles only: the destination explains itself.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/button.dart';
import '../../design/components/dialog.dart';
import '../../design/components/group.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

class MeHubScreen extends StatelessWidget {
  const MeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final user = repo.user;
    final unread = repo.unreadCount;
    final unreadSecurity = repo.notifications.where((n) => n.kind == 'security' && !n.read).length;
    final since = user.customerSince.substring(0, 4);
    return PageScaffold(
      title: context.tr(Str.navMe),
      showBack: false,
      padding: const EdgeInsets.fromLTRB(Sp.lg, 0, Sp.lg, Sp.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Profile: a name and two facts, set as a ledger line rather than a card.
        Semantics(
          container: true,
          label: '${user.fullName}. ${context.tr(MeStr.customerSince)} $since. ${user.mobile}',
          child: ExcludeSemantics(
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Monogram(user.fullName, size: 56),
              const SizedBox(width: Sp.lg),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.fullName, style: t.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('${context.tr(MeStr.customerSince)} $since', style: t.labelMuted),
                  Text(user.mobile, style: t.labelMuted.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ]),
              ),
            ]),
          ),
        ),
        if (unreadSecurity > 0) ...[
          const SizedBox(height: Sp.lg),
          NoteBlock(
            warn: true,
            title: '$unreadSecurity ${context.tr(unreadSecurity == 1 ? MeStr.unreadSecurity : MeStr.unreadSecurityPlural)}',
            body: repo.notifications.firstWhere((n) => n.kind == 'security' && !n.read).title,
            child: Tappable(
              onTap: () => Routes.toNotifications(context), semanticLabel: context.tr(MeStr.openIt), radius: Rad.sm, minSize: 44,
              child: Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: Text(context.tr(MeStr.openIt), style: t.label.copyWith(color: c.warning, fontWeight: FontWeight.w600, decoration: TextDecoration.underline)))),
            ),
          ),
        ],
        Section(title: context.tr(MeStr.groupMoney), children: [
          LinkRow(icon: LucideIcons.creditCard, title: context.tr(Str.cards), onTap: () => Routes.toCards(context)),
          LinkRow(icon: LucideIcons.gauge, title: context.tr(MeStr.limits), onTap: () => Routes.toLimits(context)),
        ]),
        Section(title: context.tr(MeStr.groupSafety), children: [
          LinkRow(icon: LucideIcons.bell, title: context.tr(Str.notifications), badge: unread > 0 ? '$unread' : null, onTap: () => Routes.toNotifications(context)),
          LinkRow(icon: LucideIcons.shieldCheck, title: context.tr(Str.security), onTap: () => Routes.toSecurity(context)),
          LinkRow(icon: LucideIcons.smartphone, title: context.tr(MeStr.devices), onTap: () => Routes.toDevices(context)),
        ]),
        Section(title: context.tr(MeStr.groupHelp), children: [
          LinkRow(icon: LucideIcons.lifeBuoy, title: context.tr(Str.help), onTap: () => Routes.toHelp(context)),
          LinkRow(icon: LucideIcons.mapPin, title: context.tr(MeStr.branches), onTap: () => Routes.toBranches(context)),
        ]),
        Section(title: context.tr(MeStr.groupApp), children: [
          LinkRow(icon: LucideIcons.slidersHorizontal, title: context.tr(Str.settings), onTap: () => Routes.toSettings(context)),
          LinkRow(icon: LucideIcons.info, title: context.tr(Str.about), onTap: () => Routes.toAbout(context)),
        ]),
        const SizedBox(height: Sp.xl),
        AmanaButton(
          label: context.tr(Str.signOut), variant: ButtonVariant.secondary, icon: LucideIcons.logOut,
          onPressed: () async {
            final ok = await showAmanaDialog(context, title: context.tr(MeStr.signOutTitle), body: context.tr(MeStr.signOutBody), confirmLabel: context.tr(Str.signOut), cancelLabel: context.tr(Str.cancel));
            if (ok && context.mounted) context.app.signOut();
          },
        ),
        Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(context.tr(MeStr.signOutHint), style: t.disclosure)),
        const SizedBox(height: Sp.xl),
        Text(context.tr(Str.unofficial), style: t.disclosure.copyWith(color: c.muted)),
      ]),
    );
  }
}
