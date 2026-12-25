// HOME: one hero, then three short lists. The plum field holds the total, what is free to spend and the three
// things people open a bank app to do. Below it: what needs you, your accounts, the last few movements.
// Anything longer lives one tap away.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/feedback.dart';
import '../../design/components/group.dart';
import '../../design/components/list_row.dart';
import '../../design/components/money_text.dart';
import '../../design/components/rosette.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/strings.dart';
import '../accounts/acc_strings.dart';
import 'today_items.dart';
import '../../l10n/tr.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _refreshing = false, _skeleton = false;
  Timer? _skelTimer;

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    _skelTimer = Timer(const Duration(milliseconds: 300), () { if (mounted && _refreshing) setState(() => _skeleton = true); });
    try {
      await context.repo.refresh();
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    } finally {
      _skelTimer?.cancel();
      if (mounted) setState(() { _refreshing = false; _skeleton = false; });
    }
  }

  @override
  void dispose() {
    _skelTimer?.cancel();
    super.dispose();
  }

  bool _scrolled = false;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: c.bg,
        child: LayoutBuilder(builder: (context, cons) {
          final side = ((cons.maxWidth - kMaxContentWidth) / 2).clamp(0.0, double.infinity);
          return Stack(children: [
            NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.depth == 0 && (n.metrics.pixels > 0) != _scrolled) setState(() => _scrolled = n.metrics.pixels > 0);
                return false;
              },
              child: RefreshIndicator(
              onRefresh: _refresh,
              edgeOffset: top,
              color: c.primary,
              backgroundColor: c.surface,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: _Hero(repo: repo, side: side)),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: side + Sp.lg),
                    sliver: SliverList.list(children: [
                      if (repo.sim.offline) Padding(padding: const EdgeInsets.only(top: Sp.lg), child: AmanaBanner(kind: BannerKind.offline, text: context.tr(Str.offlineBanner))),
                      _TodaySection(repo: repo, skeleton: _skeleton),
                      _AccountsSection(repo: repo, skeleton: _skeleton),
                      _ActivitySection(repo: repo, skeleton: _skeleton),
                      Padding(padding: const EdgeInsets.fromLTRB(Sp.xs, Sp.xl, Sp.xs, Sp.lg), child: Text(context.tr(Str.unofficial), style: context.t.disclosure)),
                      SizedBox(height: MediaQuery.paddingOf(context).bottom),
                    ]),
                  ),
                ],
              ),
            )),
            // Once the hero starts to leave, plum stays behind the status bar so its light glyphs remain readable.
            // At rest there is no cover, so the hero's pattern runs unbroken to the top edge.
            if (_scrolled) Positioned(left: 0, right: 0, top: 0, height: top, child: ColoredBox(color: c.card)),
          ]);
        }),
      ),
    );
  }
}

// ------------------------------------------------------------------ hero

class _Hero extends StatelessWidget {
  const _Hero({required this.repo, required this.side});
  final BankingRepository repo;
  final double side;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final app = context.app;
    final on = c.onCard;
    final soft = on.withValues(alpha: 0.78);
    final free = repo.accounts.where((a) => !a.isTerm).fold<int>(0, (s, a) => s + a.freeToSpendMinor);
    final today = repo.today;
    final hijri = repo.preferences.hijriDates ? ' · \u2248 ${HijriDate.fromGregorian(today).format()}' : '';
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Rad.xl)),
      child: ColoredBox(
        color: c.card,
        child: Stack(children: [
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Colors.white, Colors.transparent], stops: [0, 0.75]).createShader(r),
              child: const RosettePattern(place: RosettePlace.homeField, opacity: 0.1, color: Colors.white),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(side + Sp.gutter, MediaQuery.paddingOf(context).top + Sp.sm, side + Sp.gutter, Sp.xl),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: Image.asset('assets/shared/brand/amana-wordmark-white.png', height: 22, semanticLabel: 'Amãna Bank'))),
                _HeroIcon(icon: app.hideBalances ? LucideIcons.eyeOff : LucideIcons.eye, label: app.hideBalances ? context.tr(Str.showBalances) : context.tr(Str.hideBalances), onTap: app.toggleHideBalances),
                const SizedBox(width: Sp.sm),
                _HeroIcon(icon: LucideIcons.bell, badge: repo.unreadCount > 0, label: '${context.tr(Str.notifications)}${repo.unreadCount > 0 ? ', ${repo.unreadCount} unread' : ''}', onTap: () => Routes.toNotifications(context)),
              ]),
              const SizedBox(height: Sp.xl),
              Text(context.tr(Str.youHold), style: t.label.copyWith(color: soft)),
              const SizedBox(height: Sp.xs),
              Tappable(
                onTap: app.toggleHideBalances, minSize: 56, radius: Rad.sm, semanticLabel: app.hideBalances ? context.tr(Str.showBalances) : context.tr(Str.hideBalances), excludeSemantics: false, scale: 0.99,
                child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: MoneyText(repo.totalBalanceMinor, size: 46, color: on, dimCents: false, settle: true, weight: FontWeight.w600)),
              ),
              const SizedBox(height: Sp.xs),
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('${context.tr(AStr.freeToSpend)}  ', style: t.label.copyWith(color: soft)),
                MoneyText(free, size: 16, showCode: false, color: on, dimCents: false, settle: true),
              ]),
              const SizedBox(height: Sp.xl),
              Row(children: [
                Expanded(child: _HeroAction(icon: LucideIcons.send, label: context.tr(Str.paySend), filled: true, onTap: () => Routes.toTransfer(context))),
                const SizedBox(width: Sp.sm),
                Expanded(child: _HeroAction(icon: LucideIcons.receipt, label: context.tr(Str.payBill), onTap: () => Routes.toBills(context))),
                const SizedBox(width: Sp.sm),
                Expanded(child: _HeroAction(icon: LucideIcons.scanLine, label: context.tr(Str.payScan), onTap: () => Routes.toQrScan(context))),
              ]),
              const SizedBox(height: Sp.lg),
              Text('${context.tr(Str.heldInTrust)} · ${Dates.weekdayName(today.weekday, context.lang)} ${Dates.short(today, context.lang)}$hijri', style: t.caption.copyWith(color: soft)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _HeroIcon extends StatelessWidget {
  const _HeroIcon({required this.icon, required this.label, required this.onTap, this.badge = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool badge;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tappable(
      onTap: onTap, semanticLabel: label, excludeSemantics: true, radius: Rad.pill, minSize: kTap,
      child: Container(
        width: kTap, height: kTap,
        decoration: BoxDecoration(color: c.onCard.withValues(alpha: 0.12), shape: BoxShape.circle, border: Border.all(color: c.onCard.withValues(alpha: 0.18))),
        child: Stack(alignment: Alignment.center, children: [
          Icon(icon, size: 20, color: c.onCard),
          if (badge) Positioned(top: 10, right: 11, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: c.signal, shape: BoxShape.circle))),
        ]),
      ),
    );
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({required this.icon, required this.label, required this.onTap, this.filled = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = filled ? c.card : c.onCard;
    return Tappable(
      onTap: onTap, semanticLabel: label, excludeSemantics: true, radius: Rad.md, minSize: 64,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: Sp.xs, vertical: Sp.md),
        decoration: BoxDecoration(color: filled ? c.onCard : c.onCard.withValues(alpha: 0.12), borderRadius: Rad.rMd),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(height: 6),
          Text(label, style: context.t.label.copyWith(color: fg, fontWeight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ needs you

class _TodaySection extends StatefulWidget {
  const _TodaySection({required this.repo, required this.skeleton});
  final BankingRepository repo;
  final bool skeleton;
  @override
  State<_TodaySection> createState() => _TodaySectionState();
}

class _TodaySectionState extends State<_TodaySection> {
  bool _all = false;
  static const initial = 2;

  void _open(TodayTarget t) {
    switch (t.kind) {
      case 'murabaha': Routes.toMurabaha(context, t.id!);
      case 'musharaka': Routes.toMusharaka(context, t.id!);
      case 'receipt': Routes.toReceipt(context, t.id!);
      case 'bill': Routes.toBills(context, billAccountId: t.id);
      case 'zakat': Routes.toZakat(context);
      case 'plan': context.app.goToRoom(3);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = buildTodayItems(widget.repo);
    final shown = _all ? items : items.take(initial).toList();
    final more = items.length > initial;
    return Section(
      title: context.tr(Str.today),
      action: more ? (_all ? tl('Show fewer') : tl('Show all {0}', [items.length])) : null,
      onAction: () => setState(() => _all = !_all),
      children: widget.skeleton
          ? const [SkeletonRow(leading: true), SkeletonRow(leading: true)]
          : items.isEmpty
              ? [Padding(padding: const EdgeInsets.symmetric(vertical: Sp.lg), child: Text(context.tr(Str.nothingNeedsYou), style: context.t.body))]
              : [for (final it in shown) _TodayRow(item: it, onTap: () => _open(it.target))],
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.item, required this.onTap});
  final TodayItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = switch (item.tone) { TodayTone.overdue => c.error, TodayTone.attention => c.warning, TodayTone.neutral => c.primary };
    final word = switch (item.tone) { TodayTone.overdue => tl('Overdue'), TodayTone.attention => tl('Attention'), TodayTone.neutral => '' };
    return ListRow(
      title: item.title,
      subtitle: item.brief,
      leading: ExcludeSemantics(child: Icon(item.icon, size: 22, color: fg)),
      onTap: onTap,
      chevron: true,
      semanticLabel: '${word.isEmpty ? '' : '$word. '}${item.semantics}',
    );
  }
}

// ------------------------------------------------------------------ accounts

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({required this.repo, required this.skeleton});
  final BankingRepository repo;
  final bool skeleton;
  @override
  Widget build(BuildContext context) {
    return Section(
      title: context.tr(Str.accounts),
      action: context.tr(Str.seeAll),
      onAction: () => context.app.goToRoom(1),
      children: skeleton
          ? const [SkeletonRow(), SkeletonRow(), SkeletonRow()]
          : [
              for (final a in repo.accounts)
                ListRow(
                  title: a.name,
                  subtitle: '${a.contractIds.map((id) => repo.contract(id).name.of(context.lang)).join(' · ')} · ${a.number.substring(a.number.length - 4)}',
                  trailing: MoneyText(a.balanceMinor, size: 16, showCode: false, settle: true, weight: FontWeight.w600),
                  onTap: () => Routes.toAccountDetail(context, a.id),
                  semanticLabel: tl('{0}, {1}, held as {2}. Balance {3}', [a.name, a.maskedNumber, a.contractIds.map((id) => repo.contract(id).name.of(context.lang)).join(' and '), context.hideBalances ? 'hidden' : Money.spoken(a.balanceMinor)]),
                ),
            ],
    );
  }
}

// ------------------------------------------------------------------ activity

class _ActivitySection extends StatelessWidget {
  const _ActivitySection({required this.repo, required this.skeleton});
  final BankingRepository repo;
  final bool skeleton;
  @override
  Widget build(BuildContext context) {
    return Section(
      title: context.tr(Str.recentActivity),
      action: context.tr(Str.seeAll),
      onAction: () => Routes.toHistory(context),
      children: skeleton
          ? const [SkeletonRow(leading: true), SkeletonRow(leading: true)]
          : [for (final x in repo.recentTransactions(limit: 4)) _TxnRow(txn: x)],
    );
  }
}

class _TxnRow extends StatelessWidget {
  const _TxnRow({required this.txn});
  final Transaction txn;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final ok = txn.status == TxnStatus.completed;
    final credit = txn.amount > 0;
    final statusWord = switch (txn.status) { TxnStatus.completed => null, TxnStatus.pending => tl('Pending'), TxnStatus.held => tl('On hold'), TxnStatus.failed => tl('Failed') };
    final color = !ok ? c.muted : (credit ? c.profit : c.ink);
    return ListRow(
      title: txn.description,
      titleMaxLines: 1,
      subtitle: [Dates.dayLabel(Ymd.parse(txn.valueDate), context.repo.today, context.lang), ?statusWord].join(' · '),
      trailing: MoneyText(txn.amount, size: 16, showCode: false, signed: true, color: color, weight: FontWeight.w600),
      onTap: () => Routes.toReceipt(context, txn.id),
      semanticLabel: '${txn.description}, ${credit ? 'credit' : 'debit'} ${context.hideBalances ? 'amount hidden' : Money.spoken(txn.amount.abs())}, ${statusWord ?? 'completed'}, ${Dates.format(Ymd.parse(txn.valueDate), context.lang)}',
    );
  }
}
