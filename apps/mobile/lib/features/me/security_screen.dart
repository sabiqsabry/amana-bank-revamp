// SECURITY: sign-in method, password, idle timeout, recent sign-ins. Plain words, no jargon.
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
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/fields.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/l10n.dart';
import '../../domain/me_models.dart';
import '../../domain/me_rules.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});
  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  Future<void> _setBiometric(bool on) async {
    final repo = context.repo;
    if (on) {
      final ok = await showAmanaDialog(context, title: context.tr(MeStr.biometric), body: context.tr(MeStr.biometricPrompt), confirmLabel: context.tr(Str.continueLabel), cancelLabel: context.tr(Str.cancel));
      if (!ok || !mounted) return;
    }
    try {
      await repo.updatePreferences(repo.preferences.copyWith(biometricEnabled: on));
      if (mounted) {
        Haptics.success();
        announce(context, context.tr(on ? MeStr.biometricOn : MeStr.biometricOff));
      }
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final app = context.app;
    final t = context.t;
    final lang = context.lang;
    final activeDevices = repo.devices.where((d) => d.revokedOn == null).length;
    final mins = app.idleTimeout.inMinutes;
    return PageScaffold(
      title: context.tr(Str.security),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: grouped([
        SectionHeader(context.tr(MeStr.secSignIn), padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.xs)),
        LinkRow(icon: LucideIcons.keyRound, title: context.tr(MeStr.changePassword), subtitle: context.tr(MeStr.changePasswordHint), onTap: () => showChangePasswordSheet(context)),
        ToggleRow(title: context.tr(MeStr.biometric), subtitle: context.tr(MeStr.biometricHint), value: repo.preferences.biometricEnabled, onChanged: _setBiometric),
        SectionHeader(context.tr(MeStr.timeoutTitle), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.sm)),
        Segmented<int>(
          value: [2, 5, 10, 15].contains(mins) ? mins : 5,
          onChanged: (m) => app.setIdleTimeout(Duration(minutes: m)),
          items: [for (final m in [2, 5, 10, 15]) SegmentItem(m, '$m ${context.tr(MeStr.minutes)}')],
        ),
        Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(context.tr(MeStr.timeoutHint), style: t.disclosure)),
        SectionHeader(context.tr(MeStr.devices), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
        LinkRow(icon: LucideIcons.smartphone, title: context.tr(MeStr.devices), subtitle: '$activeDevices · ${context.tr(MeStr.devicesHint)}', onTap: () => Routes.toDevices(context), divider: false),
        SectionHeader(context.tr(MeStr.history), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
        for (final (i, e) in repo.signInHistory.indexed) _HistoryRow(e: e, lang: lang, divider: i < repo.signInHistory.length - 1),
        Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(context.tr(MeStr.notYou), style: t.disclosure)),
        const SizedBox(height: Sp.xl),
        LinkRow(icon: LucideIcons.shieldAlert, title: context.tr(MeStr.reportFraud), subtitle: context.tr(MeStr.reportFraudHint), onTap: () => Routes.toFraud(context), divider: false),
        const SizedBox(height: Sp.xl),
      ])),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.e, required this.lang, required this.divider});
  final SignInEvent e;
  final Lang lang;
  final bool divider;
  @override
  Widget build(BuildContext context) {
    final method = context.tr(switch (e.method) { SignInMethod.fingerprint => MeStr.mFingerprint, SignInMethod.passwordCode => MeStr.mPasswordCode, SignInMethod.password => MeStr.mPassword });
    final when = MeFormat.dateTime(e.at, context.lang);
    final status = context.tr(e.ok ? MeStr.historyOk : MeStr.historyBlocked);
    return ListRow(
      title: e.device, minHeight: 64, divider: divider,
      subtitle: '$when · ${e.place}',
      semanticLabel: '$status. ${e.device}. $when. ${e.place}. $method',
      trailing: MeTag(e.ok ? method : '${context.tr(MeStr.historyBlocked)} · $method', icon: e.ok ? LucideIcons.check : LucideIcons.ban, tone: e.ok ? MeTone.neutral : MeTone.bad),
    );
  }
}

Future<void> showChangePasswordSheet(BuildContext context) => showAmanaSheet<void>(context, semanticLabel: context.tr(MeStr.changePassword), builder: (_) => const _ChangePasswordSheet());

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();
  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _cur = TextEditingController(), _new = TextEditingController(), _conf = TextEditingController();
  List<PasswordProblem> _problems = const [];
  String? _serverError;
  bool _busy = false, _tried = false;

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _conf.dispose();
    super.dispose();
  }

  void _recheck() => setState(() {
        _serverError = null;
        if (_tried) _problems = checkNewPassword(current: _cur.text, next: _new.text, confirm: _conf.text, username: context.repo.user.username);
      });

  String? _msg(PasswordProblem p) => switch (p) {
        PasswordProblem.currentMissing => context.tr(MeStr.pwCurrentMissing),
        PasswordProblem.tooShort => context.tr(MeStr.pwTooShort),
        PasswordProblem.tooLong => context.tr(MeStr.pwTooLong),
        PasswordProblem.sameAsCurrent => context.tr(MeStr.pwSame),
        PasswordProblem.hasUsername => context.tr(MeStr.pwUsername),
        PasswordProblem.mismatch => context.tr(MeStr.pwMismatch),
      };

  Future<void> _submit() async {
    _tried = true;
    _problems = checkNewPassword(current: _cur.text, next: _new.text, confirm: _conf.text, username: context.repo.user.username);
    if (_problems.isNotEmpty) {
      Haptics.error();
      setState(() {});
      return;
    }
    setState(() => _busy = true);
    try {
      await context.repo.changePassword(_cur.text, _new.text);
      if (!mounted) return;
      Haptics.success();
      Navigator.of(context).pop();
      AmanaToast.show(context, context.tr(MeStr.pwChanged), kind: BannerKind.success);
    } on RepositoryException catch (e) {
      if (mounted) {
        Haptics.error();
        setState(() { _busy = false; _serverError = e.message; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    String? errFor(Set<PasswordProblem> set) => _problems.where(set.contains).map(_msg).firstOrNull;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: Motion.dur(context, Motion.fast), padding: EdgeInsets.only(bottom: bottom),
      child: SheetScaffold(
        title: context.tr(MeStr.changePassword),
        footer: AmanaButton(label: context.tr(Str.save), onPressed: _busy ? null : _submit, loading: _busy),
        child: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr(MeStr.pwRulesLead), style: t.labelMuted),
            const SizedBox(height: Sp.lg),
            AmanaTextField(
              label: context.tr(MeStr.currentPassword), controller: _cur, obscure: true, revealToggle: true, autofillHints: const [AutofillHints.password], textInputAction: TextInputAction.next,
              error: _serverError ?? errFor({PasswordProblem.currentMissing}), onChanged: (_) => _recheck(),
            ),
            const SizedBox(height: Sp.lg),
            AmanaTextField(
              label: context.tr(MeStr.newPassword), controller: _new, obscure: true, revealToggle: true, autofillHints: const [AutofillHints.newPassword], textInputAction: TextInputAction.next,
              error: errFor({PasswordProblem.tooShort, PasswordProblem.tooLong, PasswordProblem.sameAsCurrent, PasswordProblem.hasUsername}), onChanged: (_) => _recheck(),
              helper: '${_new.text.length} / 12',
            ),
            const SizedBox(height: Sp.lg),
            AmanaTextField(
              label: context.tr(MeStr.confirmPassword), controller: _conf, obscure: true, revealToggle: true, autofillHints: const [AutofillHints.newPassword], textInputAction: TextInputAction.done,
              error: errFor({PasswordProblem.mismatch}), onChanged: (_) => _recheck(), onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Sp.lg),
          ]),
        ),
      ),
    );
  }
}
