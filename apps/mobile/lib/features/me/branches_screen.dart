// BRANCHES AND ATMs: an abstract map drawn with CustomPaint (no tiles, no network), filters, open-now state.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/tappable.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hours.dart';
import '../../domain/l10n.dart';
import '../../domain/me_rules.dart';
import '../../domain/models.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

enum BranchFilter { all, branch, atm, cdm }

List<Branch> filterBranches(List<Branch> all, BranchFilter f, {required bool openNowOnly, required DateTime now}) {
  final wd = now.weekday % 7, min = now.hour * 60 + now.minute;
  return all.where((b) {
    if (f != BranchFilter.all && b.kind != f.name) return false;
    if (openNowOnly && !openNow(b.hours, wd, min).open) return false;
    return true;
  }).toList();
}

String openLabel(BuildContext context, OpenState s) {
  switch (s.kind) {
    case 'always':
      return context.tr(MeStr.brOpen24);
    case 'until':
      return '${context.tr(MeStr.brOpenUntil)} ${_h(s.closeMin!)}';
    case 'opensToday':
      return '${context.tr(MeStr.brClosedOpens)} ${_h(s.openMin!)}';
    case 'opensLater':
      final day = s.nextDay == -1 ? context.tr(MeStr.brTomorrow) : Dates.weekdayName(s.nextDay == 0 ? 7 : s.nextDay!, context.lang);
      return '${context.tr(MeStr.brClosedOpens)} $day ${_h(s.openMin!)}';
    case 'unknown':
      return context.tr(MeStr.brUnknownHours);
    default:
      return context.tr(MeStr.brClosed);
  }
}

String _h(int m) => '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}';

IconData kindIcon(String k) => switch (k) { 'atm' => LucideIcons.banknote, 'cdm' => LucideIcons.arrowDownToLine, _ => LucideIcons.landmark };

class BranchesScreen extends StatefulWidget {
  const BranchesScreen({super.key});
  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> {
  BranchFilter _filter = BranchFilter.all;
  bool _openOnly = false;
  String? _selected = 'br-hq';

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final all = repo.branches;
    final now = repo.now;
    final shown = filterBranches(all, _filter, openNowOnly: _openOnly, now: now);
    final sel = shown.where((b) => b.id == _selected).firstOrNull ?? shown.firstOrNull;
    final wd = now.weekday % 7, min = now.hour * 60 + now.minute;
    final names = <BranchFilter, L10n>{BranchFilter.all: MeStr.brAll, BranchFilter.branch: MeStr.brBranch, BranchFilter.atm: MeStr.brAtm, BranchFilter.cdm: MeStr.brCdm};
    return PageScaffold(
      title: context.tr(MeStr.branches),
      bottom: Padding(
        padding: const EdgeInsets.only(bottom: Sp.sm),
        child: FilterChips<BranchFilter>(items: [for (final f in BranchFilter.values) (f, context.tr(names[f]!))], value: _filter, onChanged: (f) => setState(() => _filter = f)),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.gutter),
          sliver: SliverList.list(children: [
            ToggleRow(title: context.tr(MeStr.brOpenNow), value: _openOnly, onChanged: (v) => setState(() => _openOnly = v), divider: false),
            const SizedBox(height: Sp.sm),
            BranchMap(all: all, shown: shown, selectedId: sel?.id, now: now, onSelect: (id) => setState(() => _selected = id)),
            Padding(padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.lg), child: Text(context.tr(MeStr.brMapNote), style: t.disclosure)),
            if (shown.isEmpty)
              EmptyState(title: context.tr(MeStr.brNone), body: context.tr(MeStr.brNoneBody), icon: LucideIcons.mapPinOff, compact: true)
            else ...[
              if (sel != null) _SelectedCard(b: sel, state: openNow(sel.hours, wd, min)),
              const SizedBox(height: Sp.lg),
              for (final (i, b) in shown.indexed) _BranchRow(b: b, state: openNow(b.hours, wd, min), selected: b.id == sel?.id, last: i == shown.length - 1, onTap: () => setState(() => _selected = b.id)),
            ],
            const SizedBox(height: Sp.xxl),
          ]),
        ),
      ],
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.b, required this.state});
  final Branch b;
  final OpenState state;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(Sp.lg),
      decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rMd, border: Border.all(color: c.outline.withValues(alpha: 0.6))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(header: true, child: Text(b.name, style: t.h3)),
        const SizedBox(height: Sp.xs),
        Text(b.address, style: t.body),
        const SizedBox(height: Sp.sm),
        Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
          MeTag(openLabel(context, state), icon: state.open ? LucideIcons.clock : LucideIcons.moon, tone: state.open ? MeTone.good : (state.known ? MeTone.neutral : MeTone.warn)),
          MeTag(context.tr(b.isPublic ? MeStr.brPublic : MeStr.brDemoPlace), icon: b.isPublic ? LucideIcons.badgeCheck : LucideIcons.flaskConical, tone: b.isPublic ? MeTone.brand : MeTone.neutral),
        ]),
        const SizedBox(height: Sp.sm),
        Text('${context.tr(MeStr.brHours)}: ${b.hours.replaceAll(' (demo)', '')}', style: t.labelMuted),
        if (b.services.isNotEmpty) Text('${context.tr(MeStr.brServices)}: ${b.services.join(', ')}', style: t.labelMuted),
        if (b.note != null) Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(b.note!, style: t.disclosure)),
        const SizedBox(height: Sp.md),
        AmanaButton(label: context.tr(MeStr.brCopy), onPressed: () => copyWithToast(context, '${b.name}, ${b.address}', context.tr(MeStr.brCopied)), variant: ButtonVariant.secondary, icon: LucideIcons.copy, expand: false, compact: true),
      ]),
    );
  }
}

class _BranchRow extends StatelessWidget {
  const _BranchRow({required this.b, required this.state, required this.selected, required this.last, required this.onTap});
  final Branch b;
  final OpenState state;
  final bool selected, last;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final open = openLabel(context, state);
    return ListRow(
      title: b.name, subtitle: '${b.city} · $open', divider: !last, minHeight: 64, chevron: false,
      semanticLabel: '${b.name}. ${b.address}. $open${selected ? '. ${context.tr(MeStr.brSelected)}' : ''}',
      leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: selected ? c.primary : c.primarySoft, shape: BoxShape.circle), child: Icon(kindIcon(b.kind), size: 19, color: selected ? c.onPrimary : c.onPrimarySoft)),
      trailing: selected ? Icon(LucideIcons.check, size: 18, color: c.primary) : null,
      onTap: onTap,
    );
  }
}

/// Schematic map. Land, a stylised west coast, a faint street grid; pins are real buttons laid over it.
class BranchMap extends StatelessWidget {
  const BranchMap({super.key, required this.all, required this.shown, required this.selectedId, required this.now, required this.onSelect});
  final List<Branch> all, shown;
  final String? selectedId;
  final DateTime now;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // Project ALL points so pins do not jump when a filter is applied; hide filtered-out ones.
    final pts = spreadPoints(projectPoints([for (final b in all) (b.lat, b.lng)]), minDist: 16);
    final shownIds = {for (final b in shown) b.id};
    final wd = now.weekday % 7, min = now.hour * 60 + now.minute;
    final t = context.t;
    return Semantics(
      container: true, label: context.tr(MeStr.brMap),
      child: AspectRatio(
        aspectRatio: 1.15,
        child: ClipRRect(
          borderRadius: Rad.rMd,
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: c.line), borderRadius: Rad.rMd),
            child: LayoutBuilder(builder: (context, cons) {
              final w = cons.maxWidth, h = cons.maxHeight;
              final order = [for (var i = 0; i < all.length; i++) i]..sort((a, b) => (all[a].id == selectedId ? 1 : 0) - (all[b].id == selectedId ? 1 : 0));
              return Stack(children: [
                Positioned.fill(child: ExcludeSemantics(child: CustomPaint(painter: _MapPainter(land: c.surfaceAlt, sea: c.primarySoft, grid: c.line, coast: c.outline)))),
                Positioned(left: 10, bottom: 10, child: ExcludeSemantics(child: Text(context.tr(MeStr.brSea), style: t.caption.copyWith(color: c.onPrimarySoft, fontStyle: FontStyle.italic)))),
                for (final i in order)
                  if (shownIds.contains(all[i].id))
                    Positioned(
                      left: w * pts[i].x / 100 - 22, top: h * pts[i].y / 100 - 22,
                      child: _Pin(b: all[i], selected: all[i].id == selectedId, open: openNow(all[i].hours, wd, min).open, onTap: () => onSelect(all[i].id)),
                    ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.b, required this.selected, required this.open, required this.onTap});
  final Branch b;
  final bool selected, open;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final size = selected ? 38.0 : 30.0;
    return Tappable(
      onTap: onTap, minSize: 44, radius: Rad.pill, scale: 0.94, excludeSemantics: true, selected: selected, semanticLabel: '${b.name}${selected ? ', ${context.tr(MeStr.brSelected)}' : ''}',
      child: SizedBox(
        width: 44, height: 44,
        child: Stack(alignment: Alignment.center, children: [
          AnimatedContainer(
            duration: Motion.dur(context, Motion.fast), width: size, height: size,
            decoration: BoxDecoration(
              color: selected ? c.primary : c.surface, shape: b.kind == 'branch' ? BoxShape.rectangle : BoxShape.circle, borderRadius: b.kind == 'branch' ? BorderRadius.circular(10) : null,
              border: Border.all(color: selected ? c.primary : c.outline, width: 1.5),
            ),
            child: Icon(kindIcon(b.kind), size: selected ? 18 : 15, color: selected ? c.onPrimary : c.ink),
          ),
          if (open) Positioned(right: 3, top: 3, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: c.profit, shape: BoxShape.circle, border: Border.all(color: c.surface, width: 1.5)))),
        ]),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({required this.land, required this.sea, required this.grid, required this.coast});
  final Color land, sea, grid, coast;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = land);
    // Faint street grid, rotated slightly so it reads as a city, not graph paper.
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.rotate(-0.22);
    final gp = Paint()..color = grid.withValues(alpha: 0.7)..strokeWidth = 1;
    final reach = math.max(s.width, s.height);
    for (double x = -reach; x < reach; x += 34) {
      canvas.drawLine(Offset(x, -reach), Offset(x, reach), gp);
    }
    for (double y = -reach; y < reach; y += 34) {
      canvas.drawLine(Offset(-reach, y), Offset(reach, y), gp);
    }
    canvas.restore();
    // West coast: the sea on the left with a gently wandering shoreline.
    final p = Path()..moveTo(0, 0)..lineTo(s.width * 0.22, 0);
    p.cubicTo(s.width * 0.30, s.height * 0.18, s.width * 0.14, s.height * 0.34, s.width * 0.20, s.height * 0.52);
    p.cubicTo(s.width * 0.26, s.height * 0.70, s.width * 0.12, s.height * 0.84, s.width * 0.18, s.height);
    p.lineTo(0, s.height);
    p.close();
    canvas.drawPath(p, Paint()..color = sea);
    canvas.drawPath(p, Paint()..color = coast.withValues(alpha: 0.7)..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.land != land || old.sea != sea || old.grid != grid;
}
