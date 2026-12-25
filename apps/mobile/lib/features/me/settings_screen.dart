// Settings: theme, language, text size, motion, balances, Hijri, plus a number/date preview,
// notification and session shortcuts, data and privacy, and reset of demo data.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/dialog.dart';
import '../../design/components/feedback.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/l10n.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/money.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.t;
    final c = context.c;
    final prefs = context.repo.preferences;
    return PageScaffold(
      title: context.tr(Str.settings),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: grouped([
        SectionHeader(context.tr(Str.theme), padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.sm)),
        Segmented<ThemeMode>(
          value: app.themeMode,
          onChanged: app.setTheme,
          items: [
            SegmentItem(ThemeMode.system, context.tr(Str.themeSystem)),
            SegmentItem(ThemeMode.light, context.tr(Str.themeLight)),
            SegmentItem(ThemeMode.dark, context.tr(Str.themeDark)),
          ],
        ),
        SectionHeader(context.tr(Str.language), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.sm)),
        Segmented<Lang>(
          value: app.lang,
          onChanged: app.setLang,
          items: [for (final l in Lang.values) SegmentItem(l, l.native, semanticLabel: l.native)],
        ),
        Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(context.tr(Str.translationNote), style: t.disclosure)),
        SectionHeader(context.tr(Str.textSize), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.sm)),
        Segmented<TextScaleChoice>(
          value: app.textScale,
          onChanged: app.setTextScale,
          items: [for (final s in TextScaleChoice.values) SegmentItem(s, s.label)],
        ),
        Container(
          margin: const EdgeInsets.only(top: Sp.md),
          padding: const EdgeInsets.all(Sp.lg),
          decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rLg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr(Str.heldInTrust), style: t.h3),
            const SizedBox(height: Sp.xs),
            MoneyText(148693542, size: 28, hidden: false),
            const SizedBox(height: Sp.xs),
            Text(context.tr(Str.sample), style: t.caption),
          ]),
        ),
        SectionHeader(context.tr(Str.display), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
        ToggleRow(title: context.tr(Str.reduceMotion), subtitle: context.tr(Str.reduceMotionHint), value: app.reduceMotion, onChanged: app.setReduceMotion),
        ToggleRow(title: context.tr(Str.hideBalances), subtitle: context.tr(Str.hideBalancesHint), value: app.hideBalances, onChanged: app.setHideBalances),
        ToggleRow(
          title: context.tr(Str.hijriDates),
          subtitle: context.tr(MeStr.setHijriNote),
          value: prefs.hijriDates,
          onChanged: (v) => context.repo.updatePreferences(prefs.copyWith(hijriDates: v)),
          divider: false,
        ),
        SectionHeader(context.tr(MeStr.setPreview), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.sm)),
        _Preview(hijri: prefs.hijriDates),
        SectionHeader(context.tr(MeStr.setSession), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
        LinkRow(icon: LucideIcons.bellRing, title: context.tr(MeStr.setNotifications), subtitle: context.tr(MeStr.notificationsHint), onTap: () => Routes.toNotificationSettings(context)),
        LinkRow(icon: LucideIcons.timer, title: context.tr(MeStr.timeoutTitle), subtitle: '${app.idleTimeout.inMinutes} ${context.tr(MeStr.minutes)}', onTap: () => Routes.toSecurity(context), divider: false),
        SectionHeader(context.tr(MeStr.setPrivacy), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.sm)),
        NoteBlock(body: context.tr(MeStr.setPrivacyBody)),
        const SizedBox(height: Sp.lg),
        Text(context.tr(MeStr.setResetHint), style: t.labelMuted),
        const SizedBox(height: Sp.sm),
        AmanaButton(
          label: context.tr(MeStr.setReset), variant: ButtonVariant.destructive, icon: LucideIcons.rotateCcw, expand: false,
          onPressed: () async {
            final repo = context.repo;
            final ok = await showAmanaDialog(context, title: context.tr(MeStr.setResetTitle), body: context.tr(MeStr.setResetBody), confirmLabel: context.tr(MeStr.setReset), cancelLabel: context.tr(Str.cancel), destructive: true);
            if (!ok) return;
            await repo.resetDemoData();
            if (context.mounted) AmanaToast.show(context, context.tr(MeStr.setResetDone), kind: BannerKind.success);
          },
        ),
        const SizedBox(height: Sp.xl),
        Text(context.tr(Str.unofficial), style: t.disclosure),
      ])),
    );
  }
}

/// Shows exactly how an amount and a date will be written with the current language and Hijri choice.
class _Preview extends StatelessWidget {
  const _Preview({required this.hijri});
  final bool hijri;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final today = context.repo.today;
    final money = Money.format(148693542);
    final date = Dates.format(today, context.lang);
    final hij = '\u2248 ${HijriDate.fromGregorian(today).format()}';
    Widget row(String label, String value, {bool serif = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Semantics(
            container: true, label: '$label: $value', excludeSemantics: true,
            child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Expanded(flex: 2, child: Text(label, style: t.labelMuted)),
              Expanded(flex: 3, child: Text(value, textAlign: TextAlign.end, style: serif ? t.money(18, w: FontWeight.w600) : t.bodyStrong)),
            ]),
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: Sp.sm),
      decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rMd, border: Border.all(color: c.line)),
      child: Column(children: [
        row(context.tr(MeStr.setPreviewMoney), money, serif: true),
        row(context.tr(MeStr.setPreviewDate), date),
        if (hijri) row(context.tr(MeStr.setPreviewHijri), hij),
        Align(alignment: AlignmentDirectional.centerStart, child: Padding(padding: const EdgeInsets.only(top: 4, bottom: 6), child: Text(context.tr(MeStr.setTextPreview), style: t.body))),
      ]),
    );
  }
}
