// ABOUT: honesty first. Unofficial concept notice, disclaimers, version, licences, demo controls, and one quiet credit line.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/controls.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

/// Matches pubspec.yaml `version: 0.1.0+1`.
const appVersion = '0.1.0';
const appBuild = '1';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final sim = context.repo.sim;
    final bullets = [context.tr(Str.illustrative), context.tr(MeStr.aboutD2), context.tr(MeStr.aboutD3), context.tr(MeStr.aboutD4)];
    return PageScaffold(
      title: context.tr(Str.about),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: grouped([
        Text(context.tr(Str.unofficial), style: t.labelMuted),
        const SizedBox(height: Sp.lg),
        NoteBlock(title: context.tr(MeStr.aboutNoticeTitle), body: context.tr(MeStr.aboutNoticeBody)),
        SectionHeader(context.tr(MeStr.aboutWhat)),
        Text(context.tr(MeStr.aboutWhatBody), style: t.body),
        SectionHeader(context.tr(MeStr.aboutDisclaimers)),
        for (final b in bullets)
          Padding(
            padding: const EdgeInsets.only(bottom: Sp.sm),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.only(top: 8, right: Sp.md), child: ExcludeSemantics(child: Container(width: 5, height: 5, decoration: BoxDecoration(color: c.muted, shape: BoxShape.circle)))),
              Expanded(child: Text(b, style: t.label.copyWith(fontWeight: FontWeight.w400))),
            ]),
          ),
        SectionHeader(context.tr(MeStr.aboutVersion)),
        _Fact(label: context.tr(MeStr.aboutBuild), value: '$appVersion ($appBuild)'),
        _Fact(label: context.tr(MeStr.aboutData), value: context.tr(MeStr.aboutDataBody)),
        _Fact(label: context.tr(MeStr.aboutLangs), value: context.tr(Str.translationNote)),
        SectionHeader(context.tr(MeStr.aboutLicences)),
        LinkRow(icon: LucideIcons.scale, title: context.tr(MeStr.licTitle), subtitle: context.tr(MeStr.aboutLicencesBody), onTap: () => Routes.toLicences(context), divider: false),
        SectionHeader(context.tr(MeStr.aboutDemoControls)),
        Text(context.tr(MeStr.aboutDemoControlsBody), style: t.labelMuted),
        AnimatedBuilder(
          animation: sim,
          builder: (context, _) => Column(children: [
            ToggleRow(title: context.tr(MeStr.simOffline), value: sim.offline, onChanged: (v) => sim.offline = v),
            ToggleRow(title: context.tr(MeStr.simFail), value: sim.failNext, onChanged: (v) => sim.failNext = v),
            ToggleRow(title: context.tr(MeStr.simUnknown), value: sim.unknownResultNext, onChanged: (v) => sim.unknownResultNext = v),
            ToggleRow(title: context.tr(MeStr.simSlow), value: sim.slow, onChanged: (v) => sim.slow = v, divider: false),
          ]),
        ),
        const SizedBox(height: Sp.xxl),
        Center(child: Text(context.tr(MeStr.developedBy), style: t.disclosure)),
        const SizedBox(height: Sp.lg),
      ])),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Sp.sm),
      child: Semantics(
        container: true, label: '$label: $value', excludeSemantics: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: t.captionStrong.copyWith(color: context.c.muted)),
          const SizedBox(height: 2),
          Text(value, style: t.label.copyWith(fontWeight: FontWeight.w400)),
        ]),
      ),
    );
  }
}
