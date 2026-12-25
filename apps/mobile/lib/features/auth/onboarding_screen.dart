import 'package:flutter/material.dart';

import '../../app/scope.dart';
import '../../design/components/button.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/share_bar.dart';
import '../../design/components/money_text.dart';
import '../../design/components/tappable.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../l10n/tr.dart';

/// Three short, honest screens. The last one carries the unofficial notice.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _i = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _next() {
    if (_i == 2) {
      context.app.finishOnboarding();
    } else {
      _page.nextPage(duration: Motion.dur(context, Motion.base), curve: Motion.ease);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final repo = context.repo;
    final pages = [
      (Str.onbTitle1, Str.onbBody1, _DemoRow(contract: repo.contract(ContractId.mudaraba))),
      (Str.onbTitle2, Str.onbBody2, const _DemoShare()),
      (Str.onbTitle3, Str.onbBody3, _DemoNotice(text: repo.notice)),
    ];
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: Column(children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Tappable(onTap: context.app.finishOnboarding, semanticLabel: context.tr(Str.skip), radius: Rad.pill, child: Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.xl), child: Text(context.tr(Str.skip), style: t.label.copyWith(color: c.muted)))),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _page, itemCount: pages.length, onPageChanged: (i) => setState(() => _i = i),
                  itemBuilder: (context, i) {
                    final (title, body, demo) = pages[i];
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(Sp.xl, Sp.xl, Sp.xl, Sp.lg),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        demo,
                        const SizedBox(height: Sp.xxl),
                        Semantics(header: true, child: Text(context.tr(title), style: t.h1)),
                        const SizedBox(height: Sp.md),
                        Text(context.tr(body), style: t.lead.copyWith(color: c.muted)),
                      ]),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.xl, 0, Sp.xl, Sp.xl),
                child: Row(children: [
                  Semantics(
                    label: tl('Page {0} of {1}', [_i + 1, pages.length]), excludeSemantics: true,
                    child: Row(children: [for (var i = 0; i < pages.length; i++) AnimatedContainer(duration: Motion.dur(context, Motion.fast), margin: const EdgeInsets.only(right: 6), width: i == _i ? 22 : 8, height: 8, decoration: BoxDecoration(color: i == _i ? c.primary : c.line, borderRadius: Rad.rPill))]),
                  ),
                  const Spacer(),
                  SizedBox(width: 180, child: AmanaButton(label: context.tr(_i == 2 ? Str.getStarted : Str.next), onPressed: _next)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A typographic demo of "every figure says what it is held as".
class _DemoRow extends StatelessWidget {
  const _DemoRow({required this.contract});
  final Contract contract;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: Sp.lg),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: context.c.line), bottom: BorderSide(color: context.c.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Amãna Savings', style: t.labelMuted),
        const SizedBox(height: Sp.xs),
        const MoneyText(148693542, size: 36, hidden: false),
        const SizedBox(height: Sp.xs),
        ContractChip(contract),
      ]),
    );
  }
}

class _DemoShare extends StatelessWidget {
  const _DemoShare();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: Sp.xl),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: context.c.line), bottom: BorderSide(color: context.c.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tl('Profit sharing (demo ratio)'), style: t.labelMuted),
        const SizedBox(height: Sp.md),
        const ShareBar(customerBps: 6000, height: 16),
      ]),
    );
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(Sp.lg),
      decoration: BoxDecoration(color: c.warningSoft, borderRadius: Rad.rMd),
      child: Text(text, style: context.t.label.copyWith(color: c.warning)),
    );
  }
}
