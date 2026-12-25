// LICENCES: a curated list (what we chose and why it is permissive) plus Flutter's own LicenseRegistry page for full texts.
import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings_me.dart';
import 'about_screen.dart';

class LicenceItem {
  const LicenceItem(this.name, this.version, this.licence, {this.note});
  final String name, version, licence;
  final String? note;
}

/// From pubspec.lock (direct and notable transitive packages) and the bundled font files.
const packageLicences = <LicenceItem>[
  LicenceItem('Flutter and Dart SDK', '3.x', 'BSD-3-Clause'),
  LicenceItem('flutter_svg', '2.6.0', 'MIT'),
  LicenceItem('shared_preferences', '2.5.6', 'BSD-3-Clause', note: 'Stores your preferences on this device only'),
  LicenceItem('lucide_icons_flutter', '4.0.5', 'ISC', note: 'Icons'),
  LicenceItem('vector_graphics', '1.3.2', 'BSD-3-Clause'),
  LicenceItem('path_parsing', '1.1.0', 'BSD-3-Clause'),
  LicenceItem('xml', '7.0.1', 'MIT'),
  LicenceItem('petitparser', '7.0.2', 'MIT'),
  LicenceItem('vector_math', '2.2.0', 'Zlib and MIT'),
];

const fontLicences = <LicenceItem>[
  LicenceItem('IBM Plex Sans', 'Regular, Medium, SemiBold', 'SIL OFL 1.1', note: 'Interface'),
  LicenceItem('IBM Plex Mono', 'Regular', 'SIL OFL 1.1', note: 'References'),
  LicenceItem('Noto Sans Sinhala', 'Regular, SemiBold', 'SIL OFL 1.1', note: 'සිංහල'),
  LicenceItem('Noto Sans Tamil', 'Regular, SemiBold', 'SIL OFL 1.1', note: 'தமிழ்'),
];

bool _registered = false;

/// Adds the bundled fonts to Flutter's LicenseRegistry so the full-text page lists them too.
void registerFontLicences() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      [for (final f in fontLicences) f.name],
      'These fonts are licensed under the SIL Open Font License, Version 1.1. Copyright belongs to their respective authors '
      '(IBM Corp.; Noto Project Authors, Google). '
      'The licence permits use, study, copying, embedding and redistribution, with or without modification, provided the licence '
      'and copyright notice stay with the font and the font is not sold by itself. Full text: https://openfontlicense.org',
    );
  });
}

class LicencesScreen extends StatelessWidget {
  const LicencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    registerFontLicences();
    return PageScaffold(
      title: context.tr(MeStr.licTitle),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: grouped([
        Text(context.tr(MeStr.licLead), style: t.labelMuted),
        SectionHeader(context.tr(MeStr.licPackages)),
        for (final (i, p) in packageLicences.indexed) _Item(p, last: i == packageLicences.length - 1),
        SectionHeader(context.tr(MeStr.licFonts)),
        for (final (i, p) in fontLicences.indexed) _Item(p, last: i == fontLicences.length - 1),
        const SizedBox(height: Sp.xl),
        AmanaButton(
          label: context.tr(MeStr.licFull), icon: LucideIcons.scrollText, variant: ButtonVariant.secondary,
          onPressed: () => showLicensePage(context: context, applicationName: 'Amãna (concept)', applicationVersion: '$appVersion ($appBuild)', applicationLegalese: context.tr(MeStr.developedBy)),
        ),
        const SizedBox(height: Sp.xl),
      ])),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.item, {required this.last});
  final LicenceItem item;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ListRow(
      title: item.name, subtitle: [item.version, if (item.note != null) item.note!].join(' · '), divider: !last, minHeight: 56, semanticLabel: '${item.name}, ${item.version}, ${item.licence}',
      trailing: Text(item.licence, style: t.captionStrong.copyWith(color: context.c.muted)),
    );
  }
}
