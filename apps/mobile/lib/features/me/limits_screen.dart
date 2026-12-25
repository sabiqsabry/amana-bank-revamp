// LIMITS: a daily limit per way of paying, with validation, and a temporary raise that needs an SMS code (simulated).
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/fields.dart';
import '../../design/components/feedback.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/sheet.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/l10n.dart';
import '../../domain/me_models.dart';
import '../../domain/me_rules.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

L10n limitName(LimitKey k) => switch (k) {
      LimitKey.ownAccount => MeStr.limOwn,
      LimitKey.amana => MeStr.limAmana,
      LimitKey.otherBank => MeStr.limOther,
      LimitKey.bills => MeStr.limBills,
      LimitKey.lankaQr => MeStr.limQr,
    };

String limitProblemText(BuildContext context, LimitProblem p) => context.tr(switch (p) {
      LimitProblem.empty => MeStr.limEmpty,
      LimitProblem.negative => MeStr.limNegative,
      LimitProblem.overBankMax => MeStr.limOverMax,
      LimitProblem.notAbove => MeStr.limNotAbove,
    });

class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final temps = repo.tempIncreases;
    return PageScaffold(
      title: context.tr(MeStr.limits),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr(MeStr.limLead), style: t.labelMuted),
        const SizedBox(height: Sp.md),
        for (final (i, k) in LimitKey.values.indexed) _LimitRow(k: k, set: repo.limit(k), temp: temps[k], last: i == LimitKey.values.length - 1),
        const SizedBox(height: Sp.lg),
        LinkRow(icon: LucideIcons.creditCard, title: context.tr(Str.cards), subtitle: context.tr(MeStr.limCardNote), onTap: () => Routes.toCards(context), divider: false),
        Padding(padding: const EdgeInsets.only(top: Sp.md), child: Text(context.tr(MeStr.limDemo), style: t.disclosure)),
      ]),
    );
  }
}

class _LimitRow extends StatelessWidget {
  const _LimitRow({required this.k, required this.set, required this.temp, required this.last});
  final LimitKey k;
  final LimitSet set;
  final TempIncrease? temp;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final name = context.tr(limitName(k));
    final frac = set.dailyUserMinor == 0 ? 0.0 : (set.usedTodayMinor / set.dailyUserMinor).clamp(0.0, 1.0);
    final left = '${Money.format(set.remainingTodayMinor)} ${context.tr(MeStr.limLeft)}';
    final used = '${Money.format(set.usedTodayMinor)} ${context.tr(MeStr.limUsed)}';
    return Tappable(
      onTap: () => showLimitSheet(context, k), minSize: 88, radius: Rad.sm, scale: 0.99, excludeSemantics: true,
      semanticLabel: '$name. ${context.tr(MeStr.limDaily)} ${Money.format(set.dailyUserMinor)}. $used. $left. ${context.tr(MeStr.limBankMax)} ${Money.format(set.dailyMaxMinor)}${temp != null ? '. ${context.tr(MeStr.limTempActive)}' : ''}',
      child: DecoratedBox(
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(name, style: t.bodyStrong)),
              Icon(LucideIcons.pencil, size: 16, color: c.muted),
            ]),
            const SizedBox(height: Sp.xs),
            Text(Money.format(set.dailyUserMinor), style: t.money(22, w: FontWeight.w600)),
            const SizedBox(height: Sp.sm),
            // Used today, drawn: the filled part is what is spent of the daily limit.
            ClipRRect(
              borderRadius: Rad.rPill,
              child: Container(
                height: 6, color: c.surfaceAlt,
                child: Align(alignment: AlignmentDirectional.centerStart, child: FractionallySizedBox(widthFactor: frac, child: Container(color: c.primary))),
              ),
            ),
            const SizedBox(height: Sp.sm),
            Text('$left · $used', style: t.labelMuted),
            Text('${context.tr(MeStr.limBankMax)} ${Money.format(set.dailyMaxMinor)} · ${context.tr(MeStr.limPerPayment)} ${Money.format(set.perTxnMaxMinor)}', style: t.caption),
            if (temp != null) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: MeTag('${context.tr(MeStr.limTempActive)} · ${context.tr(MeStr.limTempLapses)} ${Money.format(temp!.previousMinor)} ${context.tr(MeStr.limTempTonight)}', icon: LucideIcons.clock, tone: MeTone.warn)),
            if (set.note != null && k == LimitKey.otherBank) Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(set.note!, style: t.disclosure)),
          ]),
        ),
      ),
    );
  }
}

Future<void> showLimitSheet(BuildContext context, LimitKey key) => showAmanaSheet<void>(context, semanticLabel: context.tr(limitName(key)), builder: (_) => LimitSheet(limitKey: key));

enum _Step { edit, temp, otp }

class LimitSheet extends StatefulWidget {
  const LimitSheet({super.key, required this.limitKey});
  final LimitKey limitKey;
  @override
  State<LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<LimitSheet> {
  late final _amount = TextEditingController(text: Money.format(context.repo.limit(widget.limitKey).dailyUserMinor, code: false));
  final _otp = TextEditingController();
  _Step _step = _Step.edit;
  int? _minor;
  int? _tempMinor;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _minor = context.repo.limit(widget.limitKey).dailyUserMinor;
  }

  @override
  void dispose() {
    _amount.dispose();
    _otp.dispose();
    super.dispose();
  }

  LimitSet get _set => context.repo.limit(widget.limitKey);

  Future<void> _save() async {
    final chk = checkUserLimit(_minor, _set);
    if (!chk.ok) {
      Haptics.error();
      setState(() => _error = limitProblemText(context, chk.problem!));
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await context.repo.setUserLimit(widget.limitKey, _minor!);
      if (!mounted) return;
      Haptics.success();
      Navigator.of(context).pop();
      AmanaToast.show(context, context.tr(MeStr.limSaved), kind: BannerKind.success);
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.message; });
    }
  }

  void _toTemp() {
    _amount.clear();
    setState(() { _step = _Step.temp; _minor = null; _error = null; });
  }

  void _toOtp() {
    final chk = checkTemporaryIncrease(_minor, _set);
    if (!chk.ok) {
      Haptics.error();
      setState(() => _error = limitProblemText(context, chk.problem!));
      return;
    }
    setState(() { _tempMinor = _minor; _step = _Step.otp; _error = null; });
  }

  Future<void> _confirmTemp() async {
    setState(() { _busy = true; _error = null; });
    try {
      await context.repo.requestTemporaryIncrease(widget.limitKey, _tempMinor!, otp: _otp.text.trim());
      if (!mounted) return;
      Haptics.success();
      Navigator.of(context).pop();
      AmanaToast.show(context, context.tr(MeStr.limTempActive), kind: BannerKind.success);
    } on RepositoryException catch (e) {
      if (mounted) {
        Haptics.error();
        setState(() { _busy = false; _error = e.message; });
      }
    }
  }

  Future<void> _endTemp() async {
    setState(() => _busy = true);
    try {
      await context.repo.endTemporaryIncrease(widget.limitKey);
      if (mounted) Navigator.of(context).pop();
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final set = _set;
    final temp = context.repo.tempIncreases[widget.limitKey];
    final name = context.tr(limitName(widget.limitKey));
    final title = switch (_step) { _Step.edit => name, _Step.temp => context.tr(MeStr.limTemp), _Step.otp => context.tr(MeStr.limOtpTitle) };
    final live = _step == _Step.otp ? null : (_step == _Step.temp ? checkTemporaryIncrease(_minor, set) : checkUserLimit(_minor, set));
    final warn = live != null && live.ok && live.alreadyUsedMinor != null ? context.tr(MeStr.limAlreadyUsed) : null;
    return AnimatedPadding(
      duration: Motion.dur(context, Motion.fast), padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SheetScaffold(
        title: title,
        footer: switch (_step) {
          _Step.edit => AmanaButton(label: context.tr(Str.save), onPressed: _busy ? null : _save, loading: _busy),
          _Step.temp => AmanaButton(label: context.tr(Str.continueLabel), onPressed: _toOtp),
          _Step.otp => AmanaButton(label: context.tr(MeStr.limConfirm), onPressed: _busy || _otp.text.trim().length != 6 ? null : _confirmTemp, loading: _busy),
        },
        child: Padding(
          padding: const EdgeInsets.only(bottom: Sp.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_step != _Step.otp) ...[
              Text('${context.tr(MeStr.limBankMax)}: ${Money.format(set.dailyMaxMinor)} · ${context.tr(MeStr.limUsed)}: ${Money.format(set.usedTodayMinor)}', style: t.labelMuted),
              const SizedBox(height: Sp.md),
              AmountField(
                label: _step == _Step.edit ? context.tr(MeStr.limNew) : context.tr(MeStr.limTemp), controller: _amount, autofocus: _step == _Step.temp, error: _error, helper: _step == _Step.temp ? context.tr(MeStr.limTempHint) : null,
                onMinorChanged: (v) => setState(() { _minor = v; _error = null; }),
              ),
              if (warn != null) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: AmanaBanner(kind: BannerKind.warning, text: warn)),
              if (_step == _Step.edit) ...[
                const SizedBox(height: Sp.md),
                if (temp != null) AmanaBanner(title: context.tr(MeStr.limTempActive), text: '${Money.format(temp.raisedToMinor)} · ${context.tr(MeStr.limTempLapses)} ${Money.format(temp.previousMinor)} ${context.tr(MeStr.limTempTonight)}', actionLabel: context.tr(MeStr.limTempEnd), onAction: _endTemp)
                else AmanaButton(label: context.tr(MeStr.limTemp), onPressed: _toTemp, variant: ButtonVariant.quiet, expand: false, icon: LucideIcons.clock),
              ],
            ] else ...[
              Text(context.tr(MeStr.limOtpBody), style: t.labelMuted),
              const SizedBox(height: Sp.md),
              Text(Money.format(_tempMinor ?? 0), style: t.money(24, w: FontWeight.w600)),
              const SizedBox(height: Sp.lg),
              AmanaTextField(
                label: context.tr(MeStr.limOtpLabel), controller: _otp, autofocus: true, keyboardType: TextInputType.number, maxLength: 6, error: _error, textStyle: t.money(24, w: FontWeight.w600),
                autofillHints: const ['oneTimeCode'], onChanged: (_) => setState(() => _error = null), onSubmitted: (_) { if (_otp.text.trim().length == 6) _confirmTemp(); },
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
