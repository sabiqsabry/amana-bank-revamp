// Transaction history: search, filter sheet, grouped by day with sticky headers, skeleton, pull to refresh, long-press actions.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/sheet.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import 'acc_strings.dart';
import 'history_filter.dart';
import 'history_filter_sheet.dart';
import 'txn_ui.dart';
import '../../l10n/tr.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.accountId});
  final String? accountId;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _text = TextEditingController();
  Timer? _debounce;
  late HistoryFilter _filter = HistoryFilter(accountId: widget.accountId);
  List<Transaction> _items = const [];
  bool _loading = true, _failed = false;
  String? _error;
  int _token = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    final token = ++_token;
    final repo = context.repo;
    if (!quiet) setState(() { _loading = true; _failed = false; });
    try {
      final page = await repo.queryTransactions(_filter.toQuery(repo.today, _text.text));
      if (!mounted || token != _token) return;
      setState(() { _items = page.items.where(_filter.matchesRail).toList(); _loading = false; _failed = false; });
    } on RepositoryException catch (e) {
      if (!mounted || token != _token) return;
      setState(() { _loading = false; _failed = true; _error = e.message; });
    }
  }

  void _onText(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _load);
    setState(() {});
  }

  Future<void> _openFilters() async {
    final r = await showHistoryFilterSheet(context, _filter, accountScoped: widget.accountId != null);
    if (r != null && mounted) {
      setState(() => _filter = r);
      _load();
    }
  }

  void _clearAll() {
    _text.clear();
    setState(() => _filter = HistoryFilter(accountId: widget.accountId));
    _load();
  }

  void _actions(Transaction t) {
    showAmanaSheet<void>(context, semanticLabel: t.description, builder: (sheetCtx) {
      final who = t.counterparty?.name;
      return SheetScaffold(
        title: t.description,
        child: Column(children: [
          ListRow(title: context.tr(AStr.receipt), leading: const Icon(LucideIcons.receipt, size: 20), onTap: () { Navigator.of(sheetCtx).pop(); Routes.toReceipt(context, t.id); }, minHeight: 56),
          ListRow(title: context.tr(AStr.copyReference), subtitle: t.reference, leading: const Icon(LucideIcons.copy, size: 20), onTap: () { Navigator.of(sheetCtx).pop(); copyText(context, t.reference); }, minHeight: 56, chevron: false),
          if (who != null)
            ListRow(
              title: tl('More with {0}', [who]), leading: const Icon(LucideIcons.search, size: 20), divider: false, minHeight: 56,
              onTap: () { Navigator.of(sheetCtx).pop(); _text.text = who; _load(); setState(() {}); },
            ),
        ]),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final groups = groupByDay(_items);
    final scaled = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.7);
    final hasQuery = _text.text.trim().isNotEmpty || !_filter.isDefault;
    final title = widget.accountId == null ? context.tr(AStr.history) : repo.account(widget.accountId!).name;
    return PageScaffold(
      title: title,
      subtitle: widget.accountId == null ? null : context.tr(AStr.history),
      onRefresh: () => _load(quiet: true),
      banner: repo.sim.offline ? AmanaBanner(kind: BannerKind.offline, text: context.tr(Str.offlineBanner)) : null,
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(Sp.gutter, Sp.xs, Sp.gutter, Sp.sm),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: AmanaTextField(
                label: context.tr(AStr.search), controller: _text, onChanged: _onText, textInputAction: TextInputAction.search, fieldKey: const ValueKey('history-search'),
                prefix: Icon(LucideIcons.search, size: 18, color: c.muted),
                suffix: _text.text.isEmpty ? null : Tappable(onTap: () { _text.clear(); _onText(''); }, semanticLabel: context.tr(AStr.clear), minSize: 44, radius: Rad.pill, child: Icon(LucideIcons.x, size: 18, color: c.muted)),
              ),
            ),
            const SizedBox(width: Sp.sm),
            Padding(
              padding: const EdgeInsets.only(top: 26),
              child: Tappable(
                onTap: _openFilters, minSize: 48, radius: Rad.md, semanticLabel: '${context.tr(AStr.filters)}${_filter.activeCount == 0 ? '' : ', ${_filter.activeCount} on'}', excludeSemantics: true,
                child: Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(color: _filter.activeCount > 0 ? c.primarySoft : Colors.transparent, borderRadius: Rad.rMd, border: Border.all(color: _filter.activeCount > 0 ? c.primary : c.outline)),
                  child: Stack(alignment: Alignment.center, children: [
                    Icon(LucideIcons.slidersHorizontal, size: 20, color: _filter.activeCount > 0 ? c.onPrimarySoft : c.ink),
                    if (_filter.activeCount > 0) Positioned(top: 4, right: 6, child: Text('${_filter.activeCount}', style: t.captionStrong.copyWith(color: c.onPrimarySoft))),
                  ]),
                ),
              ),
            ),
          ]),
          if (!_filter.isDefault)
            Padding(
              padding: const EdgeInsets.only(top: Sp.xs),
              child: Wrap(spacing: Sp.sm, runSpacing: 0, children: [
                for (final (label, onRemove) in _activeChips()) _RemovableChip(label: label, onRemove: onRemove),
              ]),
            ),
        ]),
      ),
      slivers: [
        if (_loading)
          SliverPadding(padding: const EdgeInsets.symmetric(horizontal: Sp.gutter), sliver: const SliverToBoxAdapter(child: LedgerSkeleton(rows: 8)))
        else if (_failed)
          SliverToBoxAdapter(child: ErrorState(body: _error, onRetry: _load))
        else if (_items.isEmpty)
          SliverToBoxAdapter(
            child: hasQuery
                ? EmptyState(icon: LucideIcons.searchX, title: context.tr(AStr.noMatchTitle), body: context.tr(AStr.noMatchBody), actionLabel: tl('Clear search and filters'), onAction: _clearAll)
                : EmptyState(title: tl('No transactions yet'), body: tl('Money in and out of your accounts will appear here as it happens.')),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.gutter),
            sliver: SliverToBoxAdapter(
              child: Semantics(liveRegion: true, child: Padding(padding: EdgeInsets.only(bottom: Sp.xs), child: Text(_items.length == 1 ? tl('1 transaction') : tl('{0} transactions', [_items.length]), style: t.caption))),
            ),
          ),
          for (final (day, list) in groups)
            SliverMainAxisGroup(slivers: [
                SliverPadding(padding: EdgeInsets.symmetric(horizontal: Sp.gutter), sliver: SliverPersistentHeader(pinned: true, delegate: _DayHeader(day: day, today: repo.today, extent: 34 * scaled, bg: c.bg, line: c.line))),
                GroupSliver(sliver: SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) => TxnTile(txn: list[i], last: i == list.length - 1, onLongPress: _actions),
                )),
              ]),
          SliverToBoxAdapter(child: SizedBox(height: Sp.xxl)),
        ],
      ],
    );
  }

  List<(String, VoidCallback)> _activeChips() {
    final presetLabels = {DatePreset.last7: tl('Last 7 days'), DatePreset.thisMonth: tl('This month'), DatePreset.lastMonth: tl('Last month'), DatePreset.last3Months: tl('Last 3 months')};
    void set(HistoryFilter f) { setState(() => _filter = f); _load(); }
    return [
      if (_filter.preset != DatePreset.all) (presetLabels[_filter.preset]!, () => set(_filter.copyWith(preset: DatePreset.all))),
      if (_filter.direction != DirectionFilter.all) (_filter.direction == DirectionFilter.credit ? tl('Money in') : tl('Money out'), () => set(_filter.copyWith(direction: DirectionFilter.all))),
      for (final s in _filter.statuses) (statusWord(context, s), () => set(_filter.copyWith(statuses: {..._filter.statuses}..remove(s)))),
      for (final k in _filter.categories) (categoryWord(k), () => set(_filter.copyWith(categories: {..._filter.categories}..remove(k)))),
      for (final r in _filter.rails) (railWord(context.repo, r), () => set(_filter.copyWith(rails: {..._filter.rails}..remove(r)))),
    ];
  }
}

class _RemovableChip extends StatelessWidget {
  const _RemovableChip({required this.label, required this.onRemove});
  final String label;
  final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tappable(
      onTap: () { Haptics.tick(); onRemove(); }, minSize: 44, radius: Rad.pill, semanticLabel: tl('Remove filter {0}', [label]), excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Sp.md, vertical: 6),
        decoration: BoxDecoration(color: c.primarySoft, borderRadius: Rad.rPill),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: context.t.captionStrong.copyWith(color: c.onPrimarySoft)),
          const SizedBox(width: 6),
          Icon(LucideIcons.x, size: 14, color: c.onPrimarySoft),
        ]),
      ),
    );
  }
}

class _DayHeader extends SliverPersistentHeaderDelegate {
  _DayHeader({required this.day, required this.today, required this.extent, required this.bg, required this.line});
  final String day;
  final Ymd today;
  final double extent;
  final Color bg, line;
  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Container(
        alignment: AlignmentDirectional.bottomStart,
        padding: const EdgeInsets.only(bottom: Sp.xs),
        decoration: BoxDecoration(color: bg, border: Border(bottom: BorderSide(color: overlapsContent ? line : Colors.transparent))),
        child: DayHeaderText(day, today),
      );
  @override
  bool shouldRebuild(_DayHeader o) => o.day != day || o.extent != extent || o.bg != bg || o.line != line;
}
