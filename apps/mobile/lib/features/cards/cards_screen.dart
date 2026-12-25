// Cards: Visa debit art, freeze, where it works, daily limits with spent-today meters, details behind re-authentication, PIN, lost or stolen.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/dialog.dart';
import '../../design/components/feedback.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/components/sheet.dart';
import '../../design/components/money_text.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/strings.dart';
import '../accounts/acc_strings.dart';
import '../accounts/txn_ui.dart';
import 'card_art.dart';
import 'card_sheets.dart';
import '../../l10n/tr.dart';

class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key, this.cardId});
  final String? cardId;
  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  final Map<String, bool> _pendingControl = {};
  bool _busyFreeze = false, _skeleton = false;
  Timer? _hideTimer, _skelTimer;
  int _revealLeft = 0;

  static const revealSeconds = 30;
  bool get _revealed => _revealLeft > 0;

  @override
  void dispose() {
    _hideTimer?.cancel();
    _skelTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    _skelTimer = Timer(const Duration(milliseconds: 300), () { if (mounted) setState(() => _skeleton = true); });
    try {
      await context.repo.refresh();
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    } finally {
      _skelTimer?.cancel();
      if (mounted) setState(() => _skeleton = false);
    }
  }

  void _hide() {
    _hideTimer?.cancel();
    setState(() => _revealLeft = 0);
  }

  Future<void> _reveal(BankCard card) async {
    final ok = await showReauthSheet(context, reason: tl('Card details are hidden by default. Confirm it is you to see the number and security code for {0} seconds.', [revealSeconds]));
    if (!ok || !mounted) return;
    setState(() => _revealLeft = revealSeconds);
    _hideTimer?.cancel();
    _hideTimer = Timer.periodic(const Duration(seconds: 1), (tm) {
      if (!mounted) { tm.cancel(); return; }
      setState(() => _revealLeft--);
      if (_revealLeft <= 0) tm.cancel();
    });
  }

  Future<void> _toggleFreeze(BankCard card) async {
    final freezing = !card.frozen;
    final ok = await showAmanaDialog(
      context,
      title: freezing ? tl('Freeze this card?') : tl('Unfreeze this card?'),
      body: freezing
          ? tl('Shops, online and ATMs will decline it straight away. Payments already authorised can still post. You can unfreeze any time.')
          : tl('The card works again straight away, with the same controls and limits as before.'),
      confirmLabel: freezing ? tl('Freeze') : tl('Unfreeze'), cancelLabel: context.tr(Str.cancel), destructive: freezing,
    );
    if (!ok || !mounted) return;
    setState(() => _busyFreeze = true);
    try {
      await context.repo.setCardFrozen(card.id, freezing);
      Haptics.success();
      if (mounted) {
        final msg = freezing ? tl('Card ending {0} is frozen.', [card.last4]) : tl('Card ending {0} is active again.', [card.last4]);
        announce(context, msg);
        AmanaToast.show(context, msg, kind: BannerKind.success);
        if (freezing) _hide();
      }
    } on RepositoryException catch (e) {
      Haptics.error();
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    } finally {
      if (mounted) setState(() => _busyFreeze = false);
    }
  }

  Future<void> _report(BankCard card) async {
    final done = await showReportLostSheet(context, card);
    if (!done || !mounted) return;
    _hide();
    announce(context, tl('Card blocked'));
  }

  Future<void> _setControl(BankCard card, String control, bool v) async {
    setState(() => _pendingControl[control] = v);
    try {
      await context.repo.setCardControl(card.id, control, v);
    } on RepositoryException catch (e) {
      Haptics.error();
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    } finally {
      if (mounted) setState(() => _pendingControl.remove(control));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final cards = repo.cards;
    if (cards.isEmpty) {
      return PageScaffold(title: context.tr(Str.cards), child: EmptyState(title: tl('No card yet'), body: tl('Amãna offers Visa debit cards only. Ask at your branch to add one to this account.')));
    }
    final card = cards.firstWhere((x) => x.id == widget.cardId, orElse: () => cards.first);
    final blocked = repo.isCardBlocked(card.id);
    final off = card.frozen || blocked;
    final state = blocked ? CardArtState.blocked : (card.frozen ? CardArtState.frozen : CardArtState.active);
    final stateLabel = blocked ? context.tr(AStr.blocked) : (card.frozen ? context.tr(AStr.frozen) : null);
    final acc = repo.account(card.accountId);
    final l = card.limits;
    bool val(String k, bool actual) => _pendingControl[k] ?? actual;
    Widget toggle(String key, L10nTitle title, String sub, bool actual, {bool last = false}) => ToggleRow(
          title: title.t, subtitle: off ? title.off : sub, value: val(key, actual), divider: !last,
          onChanged: off || _pendingControl.containsKey(key) ? null : (v) => _setControl(card, key, v),
        );
    final activity = repo.recentTransactions(limit: 80, accountId: card.accountId).where((x) => x.rail == 'CARD_POS' || x.rail == 'CARD_ATM').take(5).toList();
    return PageScaffold(
      title: context.tr(Str.cards),
      subtitle: '${card.productName} \u00b7 ${acc.name}',
      onRefresh: _refresh,
      banner: repo.sim.offline ? AmanaBanner(kind: BannerKind.offline, text: context.tr(Str.offlineBanner)) : null,
      slivers: gutter([
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Sp.md, bottom: Sp.lg),
            child: CardArt(card: card, state: state, stateLabel: stateLabel, revealedNumber: _revealed ? '4000 0012 3456 ${card.last4}' : null, revealedCvv: _revealed ? '417' : null),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (blocked)
              AmanaBanner(kind: BannerKind.error, title: context.tr(AStr.blocked), text: context.tr(AStr.blockedBody))
            else if (card.frozen)
              AmanaBanner(kind: BannerKind.info, title: tl('Frozen'), text: tl('Nothing can be charged to this card. Unfreeze it when you are ready; your controls and limits are kept.'))
            else
              Row(children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: c.profit, shape: BoxShape.circle)),
                const SizedBox(width: Sp.sm),
                Expanded(child: Text(tl('{0} · ends {1} · expires {2}', [context.tr(AStr.active), card.last4, card.expiry]), style: t.label)),
              ]),
            const SizedBox(height: Sp.md),
            if (!blocked)
              AmanaButton(
                label: card.frozen ? context.tr(AStr.unfreeze) : context.tr(AStr.freeze), icon: card.frozen ? LucideIcons.sun : LucideIcons.snowflake,
                variant: card.frozen ? ButtonVariant.primary : ButtonVariant.secondary, loading: _busyFreeze, onPressed: () => _toggleFreeze(card),
              ),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(context.tr(AStr.controls))),
        if (_skeleton)
          SliverToBoxAdapter(child: Column(children: List.generate(4, (_) => const SkeletonRow())))
        else
          SliverToBoxAdapter(
            child: Group(children: [
              toggle('online', L10nTitle(context.tr(AStr.online), tl('Online off while frozen')), tl('Websites and apps that take Visa'), card.controls.online),
              toggle('overseas', L10nTitle(context.tr(AStr.overseas), tl('Overseas off while frozen')), tl('Off keeps it to Sri Lanka. Turn on before you travel'), card.controls.overseas),
              toggle('contactless', L10nTitle(context.tr(AStr.contactless), tl('Contactless off while frozen')), tl('Tap to pay at shops'), card.controls.contactless),
              toggle('atm', L10nTitle(context.tr(AStr.atm), tl('ATM off while frozen')), tl('Cash from any Visa ATM'), card.controls.atm, last: true),
              Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Align(alignment: AlignmentDirectional.centerStart, child: Text(card.onlineEnableNote, style: t.caption))),
            ]),
          ),
        SliverToBoxAdapter(child: SectionHeader(context.tr(AStr.limits), action: blocked ? null : context.tr(AStr.editLimits), onAction: blocked ? null : () => showLimitsSheet(context, card))),
        SliverToBoxAdapter(
          child: Group(padding: const EdgeInsets.all(Sp.lg), dividers: false, children: [
            _Meter(title: tl('Card spend today'), spent: l.posSpentTodayMinor, limit: l.posDailyUserMinor, bankMax: l.posDailyBankMaxMinor),
            const SizedBox(height: Sp.lg),
            _Meter(title: tl('ATM cash today'), spent: l.atmSpentTodayMinor, limit: l.atmDailyUserMinor, bankMax: l.atmDailyBankMaxMinor),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(tl('Security'))),
        SliverToBoxAdapter(
          child: Group(children: [
            if (_revealed)
              Container(
                padding: const EdgeInsets.all(Sp.md), margin: const EdgeInsets.only(bottom: Sp.sm),
                decoration: BoxDecoration(color: c.warningSoft, borderRadius: Rad.rMd),
                child: Row(children: [
                  Icon(LucideIcons.eye, size: 18, color: c.warning),
                  const SizedBox(width: Sp.sm),
                  Expanded(child: Semantics(liveRegion: false, child: Text(tl('Showing on the card above for {0} s. Demo number and code, not real.', [_revealLeft]), style: t.label))),
                  AmanaButton(label: context.tr(Str.hide), compact: true, expand: false, variant: ButtonVariant.quiet, onPressed: _hide),
                ]),
              ),
            ListRow(
              title: context.tr(AStr.reveal), subtitle: tl('Number, expiry and security code'), leading: const Icon(LucideIcons.eye, size: 20),
              onTap: blocked || _revealed ? null : () => _reveal(card), chevron: !blocked && !_revealed, minHeight: 60,
              semanticLabel: tl('{0}. Asks you to confirm it is you first.', [context.tr(AStr.reveal)]),
            ),
            ListRow(title: context.tr(AStr.changePin), subtitle: tl('Four digits, set here (simulated)'), leading: const Icon(LucideIcons.keyRound, size: 20), onTap: blocked ? null : () => showPinSheet(context), chevron: !blocked, minHeight: 60),
            ListRow(
              title: context.tr(AStr.reportLost), subtitle: blocked ? tl('Already blocked') : tl('Blocks it for good and orders a replacement'), leading: Icon(LucideIcons.ban, size: 20, color: blocked ? null : c.error),
              onTap: blocked ? null : () => _report(card), chevron: !blocked, divider: false, minHeight: 60,
            ),
          ]),
        ),
        if (blocked) ...[
          SliverToBoxAdapter(child: SectionHeader(tl('Your replacement'))),
          SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (i, s) in ['Report recorded. This card stays blocked.', tl('New card (new number) goes to {0} in 5 to 7 working days (demo).', [acc.branch]), tl('Collect it with your ID, then set a PIN there or here.')].indexed)
                Padding(padding: const EdgeInsets.only(bottom: Sp.sm), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 24, height: 24, alignment: Alignment.center, decoration: BoxDecoration(color: i == 0 ? c.profitSoft : c.primarySoft, shape: BoxShape.circle), child: i == 0 ? Icon(LucideIcons.check, size: 14, color: c.profit) : Text('${i + 1}', style: t.captionStrong.copyWith(color: c.onPrimarySoft))),
                  const SizedBox(width: Sp.md),
                  Expanded(child: Text(s, style: t.body)),
                ])),
              Text(tl('Hotline {0} (24 hours).', [card.hotline]), style: t.labelMuted),
            ]),
          ),
        ],
        SliverToBoxAdapter(child: SectionHeader(tl('Card activity'))),
        if (activity.isEmpty)
          SliverToBoxAdapter(child: EmptyState(compact: true, title: tl('No card payments yet'), body: tl('Purchases and ATM withdrawals with this card will appear here.')))
        else
          SliverToBoxAdapter(child: Group(children: [for (final x in activity) TxnTile(txn: x, last: true)])),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.only(top: Sp.lg, bottom: Sp.xl), child: Text(tl('{0} Issued {1}. {2}.', [card.note, Dates.format(Ymd.parse(card.issuedOn), context.lang), context.tr(Str.unofficial)]), style: t.disclosure))),
      ]),
    );
  }
}

class L10nTitle {
  const L10nTitle(this.t, this.off);
  final String t, off;
}

class _Meter extends StatelessWidget {
  const _Meter({required this.title, required this.spent, required this.limit, required this.bankMax});
  final String title;
  final int spent, limit, bankMax;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final left = (limit - spent).clamp(0, limit);
    final label = tl('{0}: {1} of a {2} limit. {3} left. Bank maximum {4}.', [title, Money.spoken(spent), Money.spoken(limit), Money.spoken(left), Money.spoken(bankMax)]);
    return Semantics(
      container: true, label: label,
      child: ExcludeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Expanded(child: Text(title, style: t.bodyStrong)),
            MoneyText(spent, size: 18, dimCents: true),
          ]),
          PlanLine(actual: bankMax == 0 ? 0 : spent / bankMax, plan: bankMax == 0 ? null : limit / bankMax, semanticLabel: label, height: 6),
          Text(tl('{0} left of your {1} limit · bank maximum {2} (the tick marks your limit)', [Money.formatWhole(left), Money.formatWhole(limit), Money.formatWhole(bankMax)]), style: t.caption.copyWith(color: c.muted)),
        ]),
      ),
    );
  }
}
