// DEVICES: self-service. Fixes the audit finding that a lost or replaced phone locks people out until a branch visit.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/dialog.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  Future<void> _rename(BuildContext context, Device d) async {
    final name = await showAmanaSheet<String>(context, semanticLabel: context.tr(MeStr.devRename), builder: (_) => _RenameSheet(device: d));
    if (name != null && context.mounted) AmanaToast.show(context, context.tr(MeStr.devRenamed), kind: BannerKind.success);
  }

  Future<void> _remove(BuildContext context, Device d) async {
    final repo = context.repo;
    final ok = await showAmanaDialog(context, title: '${context.tr(MeStr.devRemoveTitle)}\n${d.name}', body: context.tr(MeStr.devRemoveBody), confirmLabel: context.tr(MeStr.devRemove), cancelLabel: context.tr(Str.cancel), destructive: true);
    if (!ok || !context.mounted) return;
    try {
      await repo.revokeDevice(d.id);
      if (context.mounted) {
        Haptics.success();
        AmanaToast.show(context, '${context.tr(MeStr.devRemovedToast)}: ${d.name}', kind: BannerKind.success);
      }
    } on RepositoryException catch (e) {
      if (context.mounted) {
        Haptics.error();
        AmanaToast.show(context, e.message, kind: BannerKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final all = repo.devices;
    final active = all.where((d) => d.revokedOn == null).toList();
    final gone = all.where((d) => d.revokedOn != null).toList();
    return PageScaffold(
      title: context.tr(MeStr.devices),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: grouped([
        Text(context.tr(MeStr.devLead), style: t.labelMuted),
        const SizedBox(height: Sp.lg),
        NoteBlock(title: context.tr(MeStr.devReplaceTitle), body: context.tr(MeStr.devReplaceBody)),
        SectionHeader('${context.tr(MeStr.devActive)} (${active.length})'),
        for (final (i, d) in active.indexed) _DeviceTile(device: d, last: i == active.length - 1, onRename: () => _rename(context, d), onRemove: () => _remove(context, d)),
        Padding(
          padding: const EdgeInsets.only(top: Sp.lg),
          child: AmanaButton(label: '${context.tr(MeStr.devLost)} ${context.tr(MeStr.reportFraud)}', variant: ButtonVariant.secondary, icon: LucideIcons.shieldAlert, onPressed: () => Routes.toFraud(context)),
        ),
        if (gone.isNotEmpty) ...[
          SectionHeader(context.tr(MeStr.devRemoved)),
          for (final d in gone)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.sm),
              child: Semantics(
                container: true, label: '${d.name}. ${context.tr(MeStr.devRemovedOn)} ${MeFormat.date(d.revokedOn!, context.lang)}', excludeSemantics: true,
                child: Row(children: [
                  Icon(LucideIcons.smartphone, size: 18, color: context.c.muted),
                  const SizedBox(width: Sp.md),
                  Expanded(child: Text(d.name, style: t.label.copyWith(color: context.c.muted))),
                  const SizedBox(width: Sp.sm),
                  Flexible(child: MeTag('${context.tr(MeStr.devRemovedOn)} ${MeFormat.date(d.revokedOn!, context.lang)}', tone: MeTone.neutral)),
                ]),
              ),
            ),
        ],
        const SizedBox(height: Sp.xl),
      ])),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device, required this.last, required this.onRename, required this.onRemove});
  final Device device;
  final bool last;
  final VoidCallback onRename, onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final d = device;
    final lang = context.lang;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Sp.lg),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ExcludeSemantics(child: Container(width: 40, height: 40, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle), child: Icon(d.kind == 'browser' ? LucideIcons.globe : LucideIcons.smartphone, size: 19, color: c.onPrimarySoft))),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(d.name, style: t.bodyStrong)),
              const SizedBox(height: Sp.xs),
              Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
                if (d.current) MeTag(context.tr(MeStr.devThis), icon: LucideIcons.check, tone: MeTone.good),
                if (d.biometric) MeTag(context.tr(MeStr.devBiometric), icon: LucideIcons.fingerprint),
              ]),
              const SizedBox(height: Sp.xs),
              Text('${context.tr(MeStr.devLastActive)} ${MeFormat.dateTime(d.lastActiveAt, lang)}', style: t.labelMuted),
              Text(d.location, style: t.labelMuted),
              Text('${context.tr(MeStr.devAdded)} ${MeFormat.date(d.addedOn, lang)}', style: t.labelMuted),
            ]),
          ),
        ]),
        const SizedBox(height: Sp.sm),
        ToggleRow(
          title: context.tr(MeStr.devTrusted), subtitle: context.tr(MeStr.devTrustedHint), value: d.trusted, divider: false,
          onChanged: d.current ? null : (v) => context.repo.setDeviceTrusted(d.id, v),
        ),
        Wrap(spacing: Sp.sm, runSpacing: Sp.sm, children: [
          AmanaButton(label: context.tr(MeStr.devRename), onPressed: onRename, variant: ButtonVariant.secondary, expand: false, compact: true, semanticLabel: '${context.tr(MeStr.devRename)}: ${d.name}'),
          if (!d.current) AmanaButton(label: context.tr(MeStr.devRemove), onPressed: onRemove, variant: ButtonVariant.destructive, expand: false, compact: true, semanticLabel: '${context.tr(MeStr.devRemove)}: ${d.name}'),
        ]),
        if (d.current) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(context.tr(MeStr.devCurrentNote), style: t.disclosure)),
      ]),
    );
  }
}

class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.device});
  final Device device;
  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _ctl = TextEditingController(text: widget.device.name);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final n = _ctl.text.trim();
    if (n.isEmpty || n.length > 40) {
      setState(() => _error = context.tr(MeStr.devNameErr));
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await context.repo.renameDevice(widget.device.id, n);
      if (mounted) {
        Haptics.success();
        Navigator.of(context).pop(n);
      }
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: Motion.dur(context, Motion.fast), padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SheetScaffold(
        title: context.tr(MeStr.devRename),
        footer: AmanaButton(label: context.tr(Str.save), onPressed: _busy ? null : _save, loading: _busy),
        child: Padding(
          padding: const EdgeInsets.only(bottom: Sp.lg),
          child: AmanaTextField(label: context.tr(MeStr.devNameLabel), controller: _ctl, helper: context.tr(MeStr.devNameHint), error: _error, maxLength: 40, autofocus: true, textInputAction: TextInputAction.done, onSubmitted: (_) => _save(), onChanged: (_) => setState(() => _error = null)),
        ),
      ),
    );
  }
}
