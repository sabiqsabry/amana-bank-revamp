// Zakat calculator and payment. A helper, not a ruling. Never an automatic deduction.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/fields.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import '../../l10n/plan_strings.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});
  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  bool _consent = false;
  late String _basis;
  late int _goldMg, _silverMg, _goldPrice, _silverPrice;
  final Map<String, int> _edits = {};
  final Map<String, bool> _incl = {};
  final List<ZakatLine> _custom = [];
  int _seq = 0;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final z = context.repo.zakat;
    _basis = context.repo.zakatSettings.basis;
    _goldPrice = z.gold.pricePerGramMinor;
    _silverPrice = z.silver.pricePerGramMinor;
    final gold = z.suggestions.where((s) => s.id == 'zs-gold').firstOrNull;
    _goldMg = gold == null || _goldPrice == 0 ? 0 : roundHalfUp(gold.valueMinor * 1000, _goldPrice);
    _silverMg = 0;
  }

  /// Lines read from Amãna only when the consent switch is on.
  List<ZakatLine> _amanaLines() {
    if (!_consent) return const [];
    final out = <ZakatLine>[];
    for (final i in context.repo.zakatInputs()) {
      if (!i.id.startsWith('zs-') && !i.id.startsWith('zl-')) continue;
      if (i.id == 'zs-gold') continue;
      out.add(ZakatLine(
        id: i.id, group: i.isLiability ? ZakatGroup.liability : ZakatGroup.cash, label: i.label, valueMinor: _edits[i.id] ?? i.valueMinor,
        included: _incl[i.id] ?? i.included, fromAmana: true,
        note: i.isLiability ? tl('Read from your financing schedule. Scholars differ on how much to deduct. Edit it to suit your own guidance.') : tl('Balance on 24 Dec 2026. Edit if you want a different date or amount.'),
      ));
    }
    return out;
  }

  ZakatWorksheet _sheet() {
    final z = context.repo.zakat;
    return ZakatWorksheet(
      lines: [..._amanaLines(), ..._custom],
      gold: MetalHolding(milligrams: _goldMg, pricePerGramMinor: _goldPrice), silver: MetalHolding(milligrams: _silverMg, pricePerGramMinor: _silverPrice),
      basis: _basis, goldNisabMg: z.gold.milligrams, silverNisabMg: z.silver.milligrams, goldNisabPricePerGram: _goldPrice, silverNisabPricePerGram: _silverPrice, ratePermille: z.ratePermille,
    );
  }

  Future<void> _editLine(ZakatLine l) async {
    final res = await showAmanaSheet<_LineEdit>(context, semanticLabel: l.label, builder: (ctx) => _LineEditor(line: l));
    if (res == null || !mounted) return;
    setState(() {
      if (res.delete) {
        _custom.removeWhere((e) => e.id == l.id);
      } else if (l.fromAmana) {
        _edits[l.id] = res.value;
        _incl[l.id] = res.included;
      } else {
        final i = _custom.indexWhere((e) => e.id == l.id);
        _custom[i] = l.copyWith(valueMinor: res.value, included: res.included);
      }
    });
  }

  Future<void> _addLine(ZakatGroup g, String prompt) async {
    final res = await showAmanaSheet<_LineEdit>(context, semanticLabel: prompt, builder: (ctx) => _LineEditor(line: ZakatLine(id: 'new', group: g, label: '', valueMinor: 0), isNew: true, title: prompt));
    if (res == null || !mounted) return;
    setState(() => _custom.add(ZakatLine(id: 'c-${g.name}-${++_seq}', group: g, label: res.label.isEmpty ? prompt : res.label, valueMinor: res.value)));
  }

  Future<void> _editMetal(bool gold) async {
    final res = await showAmanaSheet<int>(context, semanticLabel: gold ? tl('Gold you own') : tl('Silver you own'), builder: (ctx) => _GramsEditor(gold: gold, initialMg: gold ? _goldMg : _silverMg, price: gold ? _goldPrice : _silverPrice));
    if (res == null || !mounted) return;
    setState(() => gold ? _goldMg = res : _silverMg = res);
  }

  Future<void> _editPrice() async {
    final z = context.repo.zakat;
    final gold = _basis == 'gold';
    final v = await showAmountSheet(context, title: tl('Price per gram ({0})', [gold ? 'gold' : 'silver']), body: tl('Demo price {0} per gram, dated {1}. Change it if you use another source. It also values the {2} you entered.', [Money.format((gold ? z.gold : z.silver).pricePerGramMinor), Dates.format(Ymd.parse(z.priceDate), context.lang), gold ? 'gold' : 'silver']), initial: gold ? _goldPrice : _silverPrice, label: tl('LKR per gram'));
    if (v == null || !mounted) return;
    setState(() => gold ? _goldPrice = v : _silverPrice = v);
  }

  Future<void> _toGive(ZakatWorksheet ws) async {
    final repo = context.repo;
    await guarded(context, () => repo.saveZakatSettings(repo.zakatSettings.copyWith(basis: _basis)));
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(_RecipientsScreen(dueMinor: ws.dueMinor, netMinor: ws.netMinor, basis: _basis)));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final lang = context.lang;
    final z = repo.zakat;
    final ws = _sheet();
    final gold = _basis == 'gold';
    final nisab = ws.nisabMinorValue;
    final nextDate = Ymd.parse(z.nextGregorianApprox);
    final hijriYear = HijriDate.fromGregorian(nextDate).year;
    final lines = ws.lines;
    List<ZakatLine> of(ZakatGroup g) => lines.where((l) => l.group == g).toList();

    Widget lineRows(ZakatGroup g) => Column(children: [
          for (final l in of(g))
            FigureRow(
              l.label, minor: l.included ? l.valueMinor : null, text: l.included ? null : tl('Left out'), note: l.note ?? (l.fromAmana ? null : tl('Entered by you')),
              trailingIcon: LucideIcons.pencil, onTap: () => _editLine(l), color: l.included ? null : c.muted,
            ),
        ]);

    Widget addButton(String label, ZakatGroup g, [String? prompt]) => Align(
          alignment: Alignment.centerLeft,
          child: IntrinsicWidth(child: AmanaButton(label: label, onPressed: () => _addLine(g, prompt ?? label), variant: ButtonVariant.quiet, expand: false, icon: LucideIcons.plus, compact: true)),
        );

    final status = !ws.aboveNisab
        ? tl('Your net wealth {0} is below the {1} nisab of {2}. On these figures nothing is due.', [Money.format(ws.netMinor), gold ? 'gold' : 'silver', Money.format(nisab)])
        : tl('Your net wealth {0} is above the {1} nisab of {2}. 2.5 % of it is {3}.', [Money.format(ws.netMinor), gold ? 'gold' : 'silver', Money.format(nisab), Money.format(ws.dueMinor)]);

    return PlanPage(
      title: context.tr(PlanStr.zakat),
      subtitle: tl('A helper you control, not a ruling.'),
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(tl('Zakat on these figures'), style: t.body.copyWith(color: c.muted)),
          const SizedBox(height: Sp.xs),
          MoneyText(ws.dueMinor, size: 48, weight: FontWeight.w600, settle: true),
          const SizedBox(height: Sp.sm),
          Semantics(liveRegion: true, child: Text(status, style: t.body)),
          SizedBox(height: Sp.lg),
          FigureRow(tl('Your Zakat date'), text: '${z.zakatLabel} $hijriYear', note: tl('≈ {0} · in {1} days. {2}', [Dates.format(nextDate, lang), z.daysAway, z.dateNote]), divider: true),
          ToggleRow(
            title: tl('Remind me a week before'), subtitle: tl('One quiet notice. No pushing, no "you owe" alerts.'), value: repo.zakatSettings.reminderOn,
            onChanged: (v) => guarded(context, () => repo.saveZakatSettings(repo.zakatSettings.copyWith(reminderOn: v))),
          ),

          // ---- assets
          SectionHeader(context.tr(PlanStr.yourAssets)),
          ToggleRow(
            title: tl('Read my Amãna balances'), value: _consent, onChanged: (v) => setState(() => _consent = v),
            subtitle: _consent ? tl('Reading your Savings, Current and Term balances for this calculation only. Edit any figure.') : tl('Off. Nothing is read until you switch this on.'),
          ),
          lineRows(ZakatGroup.cash),
          addButton(tl('Add cash or savings'), ZakatGroup.cash),
          FigureRow(tl('Gold'), minor: ws.gold.valueMinor, note: tl('{0} g at {1} per g', [_g(_goldMg), Money.format(_goldPrice)]), trailingIcon: LucideIcons.pencil, onTap: () => _editMetal(true)),
          FigureRow(tl('Silver'), minor: ws.silver.valueMinor, note: tl('{0} g at {1} per g', [_g(_silverMg), Money.format(_silverPrice)]), trailingIcon: LucideIcons.pencil, onTap: () => _editMetal(false)),
          lineRows(ZakatGroup.receivables),
          addButton(tl('Add money owed to you'), ZakatGroup.receivables, tl('Money owed to you')),
          lineRows(ZakatGroup.stock),
          addButton(tl('Add business stock'), ZakatGroup.stock, tl('Business stock')),
          lineRows(ZakatGroup.other),
          addButton(tl('Add other wealth'), ZakatGroup.other, tl('Other zakatable wealth')),

          // ---- liabilities
          SectionHeader(context.tr(PlanStr.deductions)),
          if (of(ZakatGroup.liability).isEmpty)
            Padding(padding: EdgeInsets.only(bottom: Sp.sm), child: Text(_consent ? tl('Nothing to deduct is listed.') : tl('Debts you must pay soon can be deducted. Add them, or switch on Amãna balances to read your financing instalments.'), style: t.labelMuted)),
          lineRows(ZakatGroup.liability),
          addButton(tl('Add a deductible debt'), ZakatGroup.liability, tl('Deductible debt')),

          // ---- nisab
          SectionHeader(context.tr(PlanStr.nisab)),
          Segmented<String>(
            items: [SegmentItem('gold', tl('Gold basis')), SegmentItem('silver', tl('Silver basis'))], value: _basis,
            onChanged: (v) => setState(() => _basis = v),
          ),
          SizedBox(height: Sp.md),
          Text(
            gold ? tl('Gold basis: the value of {0} g of gold. A higher bar, so fewer people owe Zakat.', [_g(z.gold.milligrams)]) : tl('Silver basis: the value of {0} g of silver. A lower bar, so more people owe Zakat. Many follow it as the safer choice.', [_g(z.silver.milligrams)]),
            style: t.body,
          ),
          SizedBox(height: Sp.sm),
          FigureRow(tl('Nisab today'), minor: nisab, bold: true, note: '${_g(gold ? z.gold.milligrams : z.silver.milligrams)} g x ${Money.format(gold ? _goldPrice : _silverPrice)}'),
          FigureRow(tl('Price per gram'), minor: gold ? _goldPrice : _silverPrice, note: tl('Price date {0} · source: demo', [Dates.format(Ymd.parse(z.priceDate), lang)]), trailingIcon: LucideIcons.pencil, onTap: _editPrice, divider: false),
          Padding(padding: EdgeInsets.only(top: Sp.xs), child: Row(children: [DemoTag(tl('demo price'))])),

          SizedBox(height: Sp.xl),
          HowItWorks(title: context.tr(PlanStr.howWorked), children: [
            for (final s in ws.steps().where((s) => s.valueMinor != 0 || s.emphasis))
              FigureRow(s.label, minor: s.valueMinor, note: s.note, bold: s.emphasis, signed: s.valueMinor < 0 && s.label.startsWith(tl('Less')), divider: !s.emphasis || s.label.startsWith(tl('Net'))),
            Padding(padding: EdgeInsets.only(top: Sp.sm), child: Text(tl('Zakat = 2.5 % of net zakatable wealth held for a lunar year, if it is at or above the nisab. Whether your assets and debts count this way is for you and your scholar to decide.'), style: t.labelMuted)),
          ]),

          // ---- history
          SectionHeader(context.tr(PlanStr.receipts)),
          for (final p in repo.zakatHistory.take(3))
            FigureRow(tl('Paid {0}', [Dates.format(Ymd.parse(p.paidOn), lang)]), minor: p.totalMinor, note: tl('{0} · {1} recipient{2} · {3}', [p.hijriLabel, p.recipients.length, p.recipients.length == 1 ? '' : 's', p.receiptNo]), trailingIcon: LucideIcons.fileText, onTap: () => _showReceipt(p)),
          IllustrativeNote(tl('Zakat is your personal obligation. This tool only helps you work out a figure and pay it where you choose. Nothing is ever taken automatically.')),
        ])),
      ],
      bar: AmanaButton(
        label: ws.dueMinor > 0 ? tl('Choose who receives {0}', [Money.format(ws.dueMinor)]) : tl('Below nisab: nothing to give'),
        onPressed: ws.dueMinor > 0 ? () => _toGive(ws) : null, icon: LucideIcons.heartHandshake,
      ),
    );
  }

  static String _g(int mg) => mg % 1000 == 0 ? '${mg ~/ 1000}' : (mg / 1000).toStringAsFixed(mg % 100 == 0 ? 1 : 3);

  void _showReceipt(ZakatPayment p) {
    final repo = context.repo;
    showAmanaSheet<void>(context, semanticLabel: tl('Zakat receipt'), builder: (ctx) {
      final t = ctx.t;
      return SheetScaffold(
        title: tl('Zakat receipt'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FigureRow(tl('Receipt'), text: p.receiptNo),
          FigureRow(tl('Paid'), text: '${Dates.format(Ymd.parse(p.paidOn), ctx.lang)} · ${p.hijriLabel}'),
          FigureRow(tl('Net zakatable wealth'), minor: p.netZakatableMinor),
          FigureRow(tl('Basis'), text: p.basis == 'gold' ? tl('Gold nisab') : tl('Silver nisab')),
          for (final r in p.recipients) FigureRow(repo.charity(r.charityId).name, minor: r.amountMinor),
          FigureRow(tl('Total'), minor: p.totalMinor, bold: true, divider: false),
          SizedBox(height: Sp.md),
          Text(p.aqad, style: t.labelMuted),
          const IllustrativeNote(),
        ]),
      );
    });
  }
}

// ---------------------------------------------------------------------------------------------- editors

class _LineEdit {
  const _LineEdit(this.value, this.included, this.label, {this.delete = false});
  final int value;
  final bool included, delete;
  final String label;
}

class _LineEditor extends StatefulWidget {
  const _LineEditor({required this.line, this.isNew = false, this.title});
  final ZakatLine line;
  final bool isNew;
  final String? title;
  @override
  State<_LineEditor> createState() => _LineEditorState();
}

class _LineEditorState extends State<_LineEditor> {
  late final TextEditingController _amt = TextEditingController(text: widget.isNew || widget.line.valueMinor == 0 ? '' : _plain(widget.line.valueMinor));
  late final TextEditingController _label = TextEditingController(text: widget.line.label);
  late bool _inc = widget.line.included;

  static String _plain(int m) {
    final (a, b) = Money.parts(m);
    return b == '00' ? a.replaceAll(',', '') : '${a.replaceAll(',', '')}.$b';
  }

  @override
  void dispose() {
    _amt.dispose();
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = Money.parse(_amt.text);
    return SheetScaffold(
      title: widget.title ?? widget.line.label,
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(label: widget.isNew ? tl('Add') : tl('Save'), onPressed: v == null ? null : () => Navigator.of(context).pop(_LineEdit(v, _inc, _label.text.trim()))),
        if (!widget.isNew && !widget.line.fromAmana) AmanaButton(label: tl('Remove this entry'), variant: ButtonVariant.quiet, onPressed: () => Navigator.of(context).pop(_LineEdit(0, false, '', delete: true))),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.isNew) ...[AmanaTextField(label: tl('Name (optional)'), controller: _label, onChanged: (_) => setState(() {})), const SizedBox(height: Sp.md)],
        AmountField(label: tl('Amount'), controller: _amt, autofocus: true, onMinorChanged: (_) => setState(() {}), helper: widget.line.fromAmana ? tl('Read from Amãna. You can change it.') : null),
        if (!widget.isNew) ToggleRow(title: tl('Include in the calculation'), value: _inc, onChanged: (x) => setState(() => _inc = x), divider: false),
        const SizedBox(height: Sp.md),
      ]),
    );
  }
}

class _GramsEditor extends StatefulWidget {
  const _GramsEditor({required this.gold, required this.initialMg, required this.price});
  final bool gold;
  final int initialMg, price;
  @override
  State<_GramsEditor> createState() => _GramsEditorState();
}

class _GramsEditorState extends State<_GramsEditor> {
  late final TextEditingController _ctl = TextEditingController(text: widget.initialMg == 0 ? '' : _ZakatScreenState._g(widget.initialMg));
  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mg = _ctl.text.isEmpty ? 0 : parseGrams(_ctl.text);
    return SheetScaffold(
      title: widget.gold ? tl('Gold you own') : tl('Silver you own'),
      footer: AmanaButton(label: tl('Save'), onPressed: mg == null ? null : () => Navigator.of(context).pop(mg)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AmanaTextField(label: tl('Weight in grams'), controller: _ctl, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), hint: '0', suffix: Padding(padding: const EdgeInsets.only(right: Sp.md), child: Text('g', style: context.t.label)), onChanged: (_) => setState(() {}),
            error: mg == null ? tl('Use digits, with up to 3 decimals.') : null, helper: mg == null ? null : tl('Worth {0} at {1} per gram.', [Money.format(MetalHolding(milligrams: mg, pricePerGramMinor: widget.price).valueMinor), Money.format(widget.price)])),
        const SizedBox(height: Sp.md),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------------- pay

class _RecipientsScreen extends StatefulWidget {
  const _RecipientsScreen({required this.dueMinor, required this.netMinor, required this.basis});
  final int dueMinor, netMinor;
  final String basis;
  @override
  State<_RecipientsScreen> createState() => _RecipientsScreenState();
}

class _RecipientsScreenState extends State<_RecipientsScreen> {
  final Map<String, int> _amounts = {};
  String _from = 'acc-sav';
  final String _key = 'zk-${DateTime.now().microsecondsSinceEpoch}';

  void _toggle(String id) {
    setState(() {
      if (_amounts.containsKey(id)) {
        _amounts.remove(id);
      } else {
        _amounts[id] = 0;
      }
      final ids = _amounts.keys.toList();
      final parts = splitEvenly(widget.dueMinor, ids.length);
      for (var i = 0; i < ids.length; i++) {
        _amounts[ids[i]] = parts[i];
      }
    });
    Haptics.tick();
  }

  Future<void> _edit(String id) async {
    final others = _amounts.entries.where((e) => e.key != id).fold<int>(0, (a, e) => a + e.value);
    final v = await showAmountSheet(context, title: tl('Amount to {0}', [context.repo.charity(id).name]), initial: _amounts[id], max: widget.dueMinor - others, maxMessage: tl('That is more than the Zakat figure. The most for this recipient is {0}.', [Money.format(widget.dueMinor - others)]));
    if (v != null && mounted) setState(() => _amounts[id] = v);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final total = _amounts.values.fold<int>(0, (a, b) => a + b);
    final eligible = repo.charities.where((e) => e.zakatEligible).toList();
    final accounts = repo.accounts.where((a) => !a.isTerm).toList();
    final from = repo.account(_from);
    final left = widget.dueMinor - total;
    return PlanPage(
      title: tl('Give your Zakat'),
      subtitle: tl('Choose where it goes. Nothing moves until you authorise.'),
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(tl('Zakat figure'), style: t.body.copyWith(color: c.muted)),
          MoneyText(widget.dueMinor, size: 36, weight: FontWeight.w600),
          const SizedBox(height: Sp.xs),
          Text(tl('Only recipients marked Zakat-eligible are listed (demo registrations).'), style: t.labelMuted),
          SectionHeader(tl('Recipients')),
          for (final ch in eligible)
            _RecipientRow(
              charity: ch, selected: _amounts.containsKey(ch.id), amount: _amounts[ch.id], onToggle: () => _toggle(ch.id), onEdit: _amounts.containsKey(ch.id) && _amounts.length > 1 ? () => _edit(ch.id) : null,
            ),
          const SizedBox(height: Sp.md),
          if (_amounts.isNotEmpty) Semantics(liveRegion: true, child: Text(left == 0 ? tl('The whole figure is allocated.') : (left > 0 ? tl('{0} of the figure is not allocated yet. You can give less now and the rest later.', [Money.format(left)]) : tl('You have allocated {0} too much.', [Money.format(-left)])), style: t.label.copyWith(color: left < 0 ? c.error : c.muted))),
          SectionHeader(tl('Pay from')),
          Segmented<String>(items: [for (final a in accounts) SegmentItem(a.id, a.name.replaceFirst('Amãna ', ''))], value: _from, onChanged: (v) => setState(() => _from = v)),
          const SizedBox(height: Sp.sm),
          Text(tl('{0}: {1} free to spend', [from.name, Money.format(from.freeToSpendMinor)]), style: t.labelMuted),
          IllustrativeNote(tl('You choose the recipient and the amount. Registration labels are demo only; check any real recipient yourself.')),
        ])),
      ],
      bar: AmanaButton(label: total <= 0 ? tl('Choose a recipient') : tl('Review {0}', [Money.format(total)]), onPressed: total <= 0 || left < 0 ? null : () => _review(total)),
    );
  }

  Future<void> _review(int total) async {
    final repo = context.repo;
    final from = repo.account(_from);
    final lang = context.lang;
    final recipients = [for (final e in _amounts.entries.where((e) => e.value > 0)) ZakatRecipient(e.key, e.value)];
    final ok = await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(MoneyFlowScreen(
      title: tl('Review Zakat'), headline: tl('You are giving'), amountMinor: total, beforeMinor: from.freeToSpendMinor,
      lines: [
        (tl('Paid from'), from.name),
        for (final r in recipients) (repo.charity(r.charityId).name, Money.format(r.amountMinor)),
        (tl('Calculated on'), tl('Net {0}, {1} nisab', [Money.format(widget.netMinor), widget.basis])),
        (tl('Digital receipt'), tl('Issued after you authorise')),
      ],
      notes: ['A receipt with a short aqad (statement of the gift) is issued for each payment.', tl('No fee. No automatic repeat.')],
      confirmBody: tl('This gives {0} as Zakat from {1} now. You can see the receipt afterwards.', [Money.format(total), from.name]),
      run: () async {
        final p = await repo.payZakat(ZakatPayRequest(id: _key, fromAccountId: _from, basis: widget.basis, netZakatableMinor: widget.netMinor, recipients: recipients));
        final after = repo.account(_from).freeToSpendMinor;
        return FlowResult(
          title: tl('Zakat given'), message: tl('Your Zakat has been given'), amountMinor: p.totalMinor, balanceBeforeMinor: from.freeToSpendMinor, balanceAfterMinor: after, reference: p.receiptNo,
          rows: [for (final r in p.recipients) (repo.charity(r.charityId).name, Money.format(r.amountMinor)), (tl('Date'), '${Dates.format(Ymd.parse(p.paidOn), lang)} · ${p.hijriLabel}')],
        );
      },
    )));
    if (ok == true && mounted) Navigator.of(context).pop(true);
  }
}

class _RecipientRow extends StatelessWidget {
  const _RecipientRow({required this.charity, required this.selected, required this.amount, required this.onToggle, required this.onEdit});
  final Charity charity;
  final bool selected;
  final int? amount;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(children: [
        Expanded(
          child: Tappable(
            onTap: onToggle, selected: selected, minSize: 64, scale: 0.99, radius: Rad.sm,
            semanticLabel: '${charity.name}. ${charity.cause}. ${charity.registrationNote}. ${selected ? 'Selected' : 'Not selected'}', excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.md),
              child: Row(children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120), width: 24, height: 24,
                  decoration: BoxDecoration(color: selected ? c.primary : Colors.transparent, border: Border.all(color: selected ? c.primary : c.outline, width: 1.5), borderRadius: BorderRadius.circular(6)),
                  child: selected ? Icon(LucideIcons.check, size: 16, color: c.onPrimary) : null,
                ),
                const SizedBox(width: Sp.md),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(charity.name, style: t.bodyStrong, maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(tl('{0} · demo registration', [charity.cause]), style: t.labelMuted),
                ])),
              ]),
            ),
          ),
        ),
        if (selected && amount != null)
          Tappable(onTap: onEdit, minSize: 48, radius: Rad.sm, semanticLabel: tl('Amount {0}{1}', [Money.spoken(amount!), onEdit == null ? '' : ', tap to change']), excludeSemantics: true,
              child: Padding(padding: const EdgeInsets.only(left: Sp.sm), child: Row(children: [MoneyText(amount!, size: 16, showCode: false), if (onEdit != null) ...[const SizedBox(width: 4), Icon(LucideIcons.pencil, size: 14, color: c.muted)]]))),
      ]),
    );
  }
}
