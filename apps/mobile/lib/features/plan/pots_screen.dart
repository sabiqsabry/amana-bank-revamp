// Pots: sub-ledgers carved out of Savings. List, Ramadan countdown, create.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/controls.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/components/sheet.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import '../../l10n/plan_strings.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

String aheadBehindText(PotStatus s) {
  if (s.deltaMinor == null) return tl('No monthly plan set.');
  if (s.deltaMinor == 0) return tl('On plan.');
  return s.isAhead ? tl('Ahead of plan by {0}.', [Money.format(s.deltaMinor!)]) : tl('Behind plan by {0}.', [Money.format(-s.deltaMinor!)]);
}

class PotsScreen extends StatelessWidget {
  const PotsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final today = repo.today;
    final pots = repo.pots;
    final total = pots.fold<int>(0, (a, p) => a + p.balanceMinor);
    final cal = repo.calendar;
    final sav = repo.account('acc-sav');
    final eid = pots.where((p) => p.kind == 'dated').firstOrNull;

    return PlanPage(
      title: context.tr(PlanStr.pots),
      subtitle: context.tr(PlanStr.potsSub),
      onRefresh: () => repo.refresh(),
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          RamadanStrip(days: cal.daysToRamadan, date: Dates.format(Ymd.parse(cal.ramadanStartApprox), context.lang)),
          if (eid != null && eid.targetMinor != null && eid.balanceMinor < eid.targetMinor!) ...[
            Text(tl('{0}: {1} to go. Ramadan is {2} days away, so about {3} a month would cover it before then.', [eid.name, Money.format(eid.targetMinor! - eid.balanceMinor), cal.daysToRamadan, Money.format(((eid.targetMinor! - eid.balanceMinor) * 30 + cal.daysToRamadan - 1) ~/ cal.daysToRamadan)]), style: t.labelMuted),
          ],
          const SizedBox(height: Sp.lg),
          Text(tl('Set aside across {0} pot{1}', [pots.length, pots.length == 1 ? '' : 's']), style: t.body.copyWith(color: c.muted)),
          MoneyText(total, size: 40, weight: FontWeight.w600),
          const SizedBox(height: Sp.xs),
          Text(tl('Pots stay inside {0}. They are carved out of what you can spend, not moved elsewhere.', [sav.name]), style: t.labelMuted),
          SectionHeader(tl('Your pots')),
          if (pots.isEmpty) EmptyState(title: tl('No pots yet'), body: tl('A pot sets money aside for one purpose. Start with Hajj, Eid or an emergency buffer.'), icon: LucideIcons.sprout, actionLabel: tl('Create a pot'), onAction: () => _create(context), compact: true),
          for (final p in pots) _PotRow(pot: p, status: potStatus(p, today)),
          IllustrativeNote(tl('Pots are a budgeting aid inside your Mudaraba savings. They are not a separate product.')),
        ])),
      ],
      bar: AmanaButton(label: tl('New pot'), icon: LucideIcons.plus, onPressed: () => _create(context)),
    );
  }

  static Future<void> _create(BuildContext context) async {
    final id = await showAmanaSheet<String>(context, semanticLabel: tl('New pot'), builder: (ctx) => const PotEditor());
    if (id != null && context.mounted) Routes.toPotDetail(context, id);
  }
}

class _PotRow extends StatelessWidget {
  const _PotRow({required this.pot, required this.status});
  final Pot pot;
  final PotStatus status;
  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final target = pot.targetMinor;
    final actual = pot.progress ?? 0;
    final plan = status.plannedNowMinor == null || target == null || target == 0 ? null : status.plannedNowMinor! / target;
    final label = target == null ? tl('No target') : '${(actual * 100).round()} % of ${Money.formatWhole(target)}';
    return Tappable(
      onTap: () => Routes.toPotDetail(context, pot.id), minSize: 88, radius: Rad.sm, scale: 0.99,
      semanticLabel: '${pot.name}. ${Money.spoken(pot.balanceMinor)}. $label. ${aheadBehindText(status)}', excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Sp.lg),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(pot.name, style: t.h3)),
                MoneyText(pot.balanceMinor, size: 20, weight: FontWeight.w600),
                Padding(padding: const EdgeInsetsDirectional.only(start: Sp.sm, top: 4), child: Icon(LucideIcons.chevronRight, size: 18, color: c.muted)),
              ]),
              const SizedBox(height: Sp.xs),
              Row(children: [
                Flexible(child: Wrap(spacing: Sp.sm, children: [for (final id in pot.contractIds) ContractChip(repo.contract(id), dense: true)])),
              ]),
              if (target != null) ...[
                const SizedBox(height: Sp.sm),
                SizedBox(width: double.infinity, child: PlanLine(actual: actual, plan: plan, semanticLabel: label)),
                const SizedBox(height: Sp.xs),
                Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: Sp.md, runSpacing: Sp.xs, children: [
                  Text(label, style: t.labelMuted),
                  if (status.deltaMinor != null) StatePill(aheadBehindText(status).replaceFirst(RegExp(r'\.$'), ''), tone: status.isBehind ? Tone.warn : (status.isAhead ? Tone.ok : Tone.neutral)),
                ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Create or edit a pot. Pops the pot id.
class PotEditor extends StatefulWidget {
  const PotEditor({super.key, this.pot});
  final Pot? pot;
  @override
  State<PotEditor> createState() => _PotEditorState();
}

class _PotEditorState extends State<PotEditor> {
  late final _name = TextEditingController(text: widget.pot?.name ?? '');
  late final _target = TextEditingController(text: _plain(widget.pot?.targetMinor));
  late final _monthly = TextEditingController(text: _plain(widget.pot?.monthlyPlanMinor));
  final _months = TextEditingController();
  String _kind = 'goal';
  bool _busy = false;
  String? _error;

  static String _plain(int? m) {
    if (m == null || m == 0) return '';
    final (a, b) = Money.parts(m);
    return b == '00' ? a.replaceAll(',', '') : '${a.replaceAll(',', '')}.$b';
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _monthly.dispose();
    _months.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = context.repo;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final tgt = Money.parse(_target.text);
      final mon = Money.parse(_monthly.text) ?? 0;
      final String id;
      if (widget.pot == null) {
        final n = int.tryParse(_months.text.trim());
        final p = await repo.createPot(name: _name.text, kind: _kind, targetMinor: tgt, targetDate: n == null ? null : repo.today.addMonths(n).iso, monthlyPlanMinor: mon);
        id = p.id;
      } else {
        await repo.updatePot(widget.pot!.id, name: _name.text.trim().isEmpty ? null : _name.text.trim(), targetMinor: tgt, monthlyPlanMinor: mon);
        id = widget.pot!.id;
      }
      if (mounted) Navigator.of(context).pop(id);
    } on RepositoryException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = tl('{0} Nothing was saved.', [e.message]);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.pot != null;
    return SheetScaffold(
      title: editing ? tl('Edit {0}', [widget.pot!.name]) : tl('New pot'),
      footer: AmanaButton(label: editing ? tl('Save changes') : tl('Create pot'), loading: _busy, onPressed: _name.text.trim().isEmpty ? null : _save),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: AmanaBanner(text: _error!, kind: BannerKind.error)),
        AmanaTextField(label: tl('Name'), controller: _name, hint: tl('Umrah, school fees, Eid'), onChanged: (_) => setState(() {}), textInputAction: TextInputAction.next),
        if (!editing) ...[
          SizedBox(height: Sp.md),
          Text(tl('Kind'), style: context.t.label),
          SizedBox(height: Sp.xs),
          Segmented<String>(items: [SegmentItem('goal', tl('Goal')), SegmentItem('dated', tl('By a date')), SegmentItem('buffer', tl('Buffer'))], value: _kind, onChanged: (v) => setState(() => _kind = v)),
        ],
        const SizedBox(height: Sp.md),
        AmountField(label: tl('Target (optional)'), controller: _target, helper: tl('Your own estimate. Not a quote.')),
        const SizedBox(height: Sp.md),
        AmountField(label: tl('Plan per month'), controller: _monthly, helper: tl('What you mean to put aside each month.')),
        if (!editing) ...[
          const SizedBox(height: Sp.md),
          AmanaTextField(label: tl('Finish in how many months? (optional)'), controller: _months, keyboardType: TextInputType.number, hint: '12'),
        ],
        const SizedBox(height: Sp.md),
      ]),
    );
  }
}
