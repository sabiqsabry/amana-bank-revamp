// NOTIFICATIONS: a ledger of what the bank told you, filterable, with the action each one points to.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/feedback.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/sheet.dart' show announce;
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/l10n.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import '../../l10n/tr.dart';
import 'me_widgets.dart';

enum NotifFilter { all, unread, security, payment, financing, profit, reminder }

/// Which notifications a filter keeps. Pure; used by the screen and tests.
List<AppNotification> filterNotifications(List<AppNotification> all, NotifFilter f) => switch (f) {
      NotifFilter.all => all,
      NotifFilter.unread => all.where((n) => !n.read).toList(),
      NotifFilter.security => all.where((n) => n.kind == 'security').toList(),
      NotifFilter.payment => all.where((n) => n.kind == 'payment').toList(),
      NotifFilter.financing => all.where((n) => n.kind == 'financing').toList(),
      NotifFilter.profit => all.where((n) => n.kind == 'profit').toList(),
      NotifFilter.reminder => all.where((n) => n.kind == 'reminder').toList(),
    };

String? notificationActionLabel(AppNotification n, BuildContext context) {
  final l = switch (n.linkScreen) {
    'transaction' => MeStr.actReceipt,
    'pot' => MeStr.actPot,
    'card' => MeStr.actCard,
    'financing' => MeStr.actFinancing,
    'devices' => MeStr.actDevices,
    'profit' => MeStr.actProfit,
    _ => null,
  };
  return l == null ? null : context.tr(l);
}

/// Opens where a notification points. Falls back to the shared router for the screens it knows.
Future<void> openNotificationLink(BuildContext context, AppNotification n) async {
  final id = n.linkId;
  switch (n.linkScreen) {
    case 'pot':
      if (id != null) return Routes.toPotDetail(context, id);
    case 'profit':
      return Routes.toProfitStatement(context);
    case final s?:
      return Routes.fromNotificationLink(context, s, id);
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotifFilter _filter = NotifFilter.all;

  Future<void> _markAll() async {
    try {
      await context.repo.markAllNotificationsRead();
      if (mounted) announce(context, context.tr(MeStr.allCaughtUp));
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final all = repo.notifications;
    final items = filterNotifications(all, _filter);
    final lang = context.lang;
    final today = repo.today;
    final label = <NotifFilter, L10n>{
      NotifFilter.all: MeStr.filterAll, NotifFilter.unread: MeStr.filterUnread, NotifFilter.security: MeStr.filterSecurity, NotifFilter.payment: MeStr.filterPayments,
      NotifFilter.financing: MeStr.filterFinancing, NotifFilter.profit: MeStr.filterProfit, NotifFilter.reminder: MeStr.filterReminders,
    };
    return PageScaffold(
      title: context.tr(Str.notifications),
      actions: [
        if (repo.unreadCount > 0) HeaderAction(icon: LucideIcons.checkCheck, label: context.tr(MeStr.markAllRead), onTap: _markAll),
        HeaderAction(icon: LucideIcons.bellRing, label: context.tr(MeStr.notifSettings), onTap: () => Routes.toNotificationSettings(context)),
      ],
      bottom: Padding(
        padding: const EdgeInsets.only(bottom: Sp.sm),
        child: FilterChips<NotifFilter>(
          items: [for (final f in NotifFilter.values) (f, context.tr(label[f]!) + (f == NotifFilter.unread && repo.unreadCount > 0 ? ' ${repo.unreadCount}' : ''))],
          value: _filter, onChanged: (f) => setState(() => _filter = f),
        ),
      ),
      slivers: [
        if (items.isEmpty)
          SliverToBoxAdapter(child: EmptyState(title: _filter == NotifFilter.unread ? context.tr(MeStr.allCaughtUp) : context.tr(MeStr.nothingHere), body: context.tr(MeStr.nothingHereBody), icon: LucideIcons.bellOff))
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.gutter),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final n = items[i];
                return NotificationTile(
                  n: n,
                  when: _when(n.createdAt, today, lang),
                  last: i == items.length - 1,
                  onTap: () async {
                    if (!n.read) repo.markNotificationRead(n.id);
                    await openNotificationLink(context, n);
                  },
                );
              },
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }

  String _when(String iso, Ymd today, Lang lang) {
    final d = Ymd.parse(iso);
    final diff = d.daysUntil(today);
    final day = diff == 0 ? context.tr(Str.today) : diff == 1 ? context.tr(MeStr.yesterday) : Dates.short(d, lang);
    return '$day, ${Dates.time(iso)}';
  }
}

class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.n, required this.when, required this.onTap, this.last = false});
  final AppNotification n;
  final String when;
  final VoidCallback onTap;
  final bool last;

  IconData get _icon => switch (n.kind) {
        'security' => LucideIcons.shieldAlert,
        'payment' => LucideIcons.arrowDownLeft,
        'financing' => LucideIcons.fileText,
        'profit' => LucideIcons.sprout,
        _ => LucideIcons.bellRing,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final action = notificationActionLabel(n, context);
    final tone = switch (n.severity) { 'high' => c.error, 'warning' => c.warning, _ => c.onPrimarySoft };
    final toneBg = switch (n.severity) { 'high' => c.errorSoft, 'warning' => c.warningSoft, _ => c.primarySoft };
    final held = n.quietDelayed ? '${context.tr(MeStr.heldUntil)} ${Dates.time(n.deliveredAt)}' : null;
    final passed = n.alwaysDeliver && n.quietInWindow ? context.tr(MeStr.passedQuiet) : null;
    final sev = n.severity == 'high' ? context.tr(MeStr.sevHigh) : n.severity == 'warning' ? context.tr(MeStr.sevWarning) : null;
    final label = [if (!n.read) context.tr(MeStr.unread), ?sev, tlData(n.title), tlData(n.body), when, ?held, ?passed, ?action].join('. ');
    return Tappable(
      onTap: onTap, semanticLabel: label, excludeSemantics: true, radius: Rad.sm, scale: 0.99, minSize: 72,
      child: DecoratedBox(
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.lg),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(width: 40, height: 40, decoration: BoxDecoration(color: toneBg, shape: BoxShape.circle), child: Icon(_icon, size: 19, color: tone)),
              if (!n.read) Positioned(top: -2, right: -2, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle, border: Border.all(color: c.bg, width: 2)))),
            ]),
            const SizedBox(width: Sp.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tlData(n.title), style: n.read ? t.bodyStrong.copyWith(fontWeight: FontWeight.w400) : t.bodyStrong),
                const SizedBox(height: 2),
                Text(tlData(n.body), style: t.label.copyWith(color: c.muted, fontWeight: FontWeight.w400), maxLines: 4, overflow: TextOverflow.ellipsis),
                const SizedBox(height: Sp.sm),
                Wrap(spacing: Sp.sm, runSpacing: Sp.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(when, style: t.caption),
                  if (held != null) MeTag(held, icon: LucideIcons.moon, tone: MeTone.brand),
                  if (passed != null) MeTag(passed, icon: LucideIcons.shieldCheck, tone: MeTone.good),
                  if (action != null) Text(action, style: t.captionStrong.copyWith(color: c.primary, decoration: TextDecoration.underline)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
