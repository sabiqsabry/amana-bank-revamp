// HELP: search the FAQ in the chosen language, then real public contact facts. Fraud help is one tap away.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/l10n.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

/// FAQs whose question or answer contains every word typed, in the chosen language. Pure; used by tests.
List<Faq> searchFaqs(List<Faq> all, String query, Lang lang) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return all;
  return all.where((f) {
    final hay = '${f.q.of(lang)} ${f.a.of(lang)}'.toLowerCase();
    return words.every(hay.contains);
  }).toList();
}

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _search = TextEditingController();
  String? _open;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final help = context.repo.help;
    final t = context.t;
    final c = context.c;
    final lang = context.lang;
    final faqs = searchFaqs(help.faqs, _search.text, lang);
    return PageScaffold(
      title: context.tr(Str.help),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: grouped([
        Container(
          padding: const EdgeInsets.all(Sp.lg),
          decoration: BoxDecoration(color: c.errorSoft, borderRadius: Rad.rMd),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(header: true, child: Text(context.tr(MeStr.fraudTitle), style: t.bodyStrong.copyWith(color: c.error))),
            const SizedBox(height: Sp.xs),
            Text(context.tr(MeStr.fraudLead), style: t.label.copyWith(color: c.ink, fontWeight: FontWeight.w400)),
            const SizedBox(height: Sp.md),
            AmanaButton(label: context.tr(MeStr.helpFraudCta), onPressed: () => Routes.toFraud(context), variant: ButtonVariant.destructive, icon: LucideIcons.shieldAlert, compact: true),
          ]),
        ),
        const SizedBox(height: Sp.xl),
        AmanaTextField(
          label: context.tr(MeStr.helpSearch), controller: _search, hint: context.tr(MeStr.helpSearchHint), prefix: Icon(LucideIcons.search, size: 18, color: c.muted),
          textInputAction: TextInputAction.search, onChanged: (_) => setState(() => _open = null),
        ),
        SectionHeader(context.tr(MeStr.helpAnswers), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
        if (faqs.isEmpty) EmptyState(title: context.tr(MeStr.helpNoMatch), body: context.tr(MeStr.helpNoMatchBody), icon: LucideIcons.searchX, compact: true)
        else
          for (final (i, f) in faqs.indexed) _FaqTile(faq: f, lang: lang, open: _open == f.id, last: i == faqs.length - 1, onTap: () => setState(() => _open = _open == f.id ? null : f.id)),
        SectionHeader(context.tr(MeStr.helpContact), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
        _ContactRow(icon: LucideIcons.phone, title: context.tr(MeStr.helpCallCentre), number: help.callCentre, note: help.callCentreHours == '24 hours' ? context.tr(MeStr.brOpen24) : help.callCentreHours),
        _ContactRow(icon: LucideIcons.messageCircle, title: context.tr(MeStr.helpWhatsapp), number: help.whatsapp),
        _ContactRow(icon: LucideIcons.creditCard, title: context.tr(MeStr.helpCardHotline), number: help.cardHotline, divider: false),
        Padding(padding: const EdgeInsets.only(top: Sp.md), child: Text(context.tr(MeStr.helpConceptNote), style: t.disclosure)),
        Padding(padding: const EdgeInsets.only(top: Sp.lg), child: NoteBlock(title: context.tr(MeStr.helpOmbudsman), body: help.ombudsmanNote)),
        const SizedBox(height: Sp.xl),
      ])),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.faq, required this.lang, required this.open, required this.last, required this.onTap});
  final Faq faq;
  final Lang lang;
  final bool open, last;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return DecoratedBox(
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tappable(
          onTap: onTap, semanticLabel: faq.q.of(lang), semanticHint: open ? null : null, excludeSemantics: true, selected: open, radius: Rad.sm, scale: 0.99, minSize: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Sp.md),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(child: Text(faq.q.of(lang), style: t.bodyStrong)),
              const SizedBox(width: Sp.sm),
              Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: c.muted),
            ]),
          ),
        ),
        if (open) Padding(padding: const EdgeInsets.only(bottom: Sp.lg), child: Semantics(liveRegion: true, child: Text(faq.a.of(lang), style: t.body.copyWith(color: c.ink.withValues(alpha: 0.9))))),
      ]),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.title, required this.number, this.note, this.divider = true});
  final IconData icon;
  final String title, number;
  final String? note;
  final bool divider;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ListRow(
      title: title, subtitle: [number, ?note].join(' · '), minHeight: 64, divider: divider, chevron: false,
      semanticLabel: '$title. $number. ${context.tr(MeStr.helpCopy)}',
      leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle), child: Icon(icon, size: 19, color: c.onPrimarySoft)),
      trailing: Icon(LucideIcons.copy, size: 18, color: c.primary),
      onTap: () => copyWithToast(context, number, context.tr(MeStr.helpCopied)),
    );
  }
}
