import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/rosette.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/l10n.dart';
import '../../l10n/strings.dart';
import '../../l10n/strings_me.dart';
import '../../l10n/tr.dart';

enum _Step { credentials, otp, unlock }

/// Username + password, then a 6-digit code (auto-advance, paste, autofill), or biometrics (simulated).
/// Shows attempts left, a lock with self-service unlock, a language switcher, a visible demo hint and the unofficial label.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _user = TextEditingController(), _pass = TextEditingController(), _otp = TextEditingController();
  final _otpFocus = FocusNode();
  _Step _step = _Step.credentials;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _otp.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  Future<void> _submitCredentials() async {
    if (_busy) return;
    if (_user.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = tl('Enter your username and password.'));
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await context.repo.signIn(_user.text, _pass.text);
      if (!mounted) return;
      setState(() { _step = _Step.otp; _busy = false; });
      WidgetsBinding.instance.addPostFrameCallback((_) => _otpFocus.requestFocus());
    } on AuthException catch (e) {
      Haptics.error();
      if (mounted) setState(() { _busy = false; _error = e.message; if (e.locked) _step = _Step.unlock; });
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.message; });
    }
  }

  Future<void> _submitOtp() async {
    if (_busy || _otp.text.length != 6) return;
    setState(() { _busy = true; _error = null; });
    try {
      if (_step == _Step.unlock) {
        await context.repo.unlockAccount(_otp.text);
        if (!mounted) return;
        _otp.clear();
        setState(() { _busy = false; _step = _Step.credentials; _error = null; });
        AmanaToast.show(context, tl('Unlocked. Sign in again.'), kind: BannerKind.success);
      } else {
        await context.repo.verifyOtp(_otp.text);
        Haptics.success();
        // The app root swaps to the shell when the repository reports authenticated.
      }
    } on AuthException catch (e) {
      Haptics.error();
      _otp.clear();
      if (mounted) setState(() { _busy = false; _error = e.message; if (e.locked) _step = _Step.unlock; });
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.message; });
    }
  }

  Future<void> _biometric() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      await context.repo.signInWithBiometrics();
      Haptics.success();
    } on RepositoryException catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final repo = context.repo;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
      color: c.bg,
      child: LayoutBuilder(builder: (context, cons) {
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: cons.maxHeight),
            child: Column(children: [
              // brand panel: sign-in backdrop is one of the five allowed rosette places
              Container(
                width: double.infinity, color: c.card, padding: EdgeInsets.only(top: top + Sp.sm),
                child: RosetteBackdrop(
                  place: RosettePlace.authBackdrop, opacity: 0.10, tile: 64, fadeBottom: true, color: c.onCard,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Sp.xl, Sp.sm, Sp.md, Sp.xxl),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Align(alignment: AlignmentDirectional.centerEnd, child: _LangSwitch()),
                      const SizedBox(height: Sp.lg),
                      Semantics(label: 'Amãna', image: true, child: Image.asset('assets/shared/brand/amana-wordmark-white.png', width: 190)),
                      const SizedBox(height: Sp.sm),
                      Text(context.tr(Str.heldInTrust), style: t.lead.copyWith(color: c.onCard.withValues(alpha: 0.85))),
                    ]),
                  ),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.all(Sp.xl),
                    child: AutofillGroup(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Semantics(header: true, child: Text(_step == _Step.credentials ? context.tr(Str.signInTitle) : (_step == _Step.unlock ? tl('Unlock sign-in') : context.tr(Str.otpTitle)), style: t.h2)),
                        const SizedBox(height: Sp.lg),
                        if (context.app.sessionExpired) ...[AmanaBanner(title: context.tr(MeStr.expiredTitle), text: context.tr(MeStr.expiredBody)), const SizedBox(height: Sp.lg)],
                        if (_step == _Step.credentials) ..._credentials(context, repo) else ..._otpView(context),
                        const SizedBox(height: Sp.xl),
                        _DemoHint(text: context.tr(Str.demoHint)),
                        const SizedBox(height: Sp.lg),
                        Text(context.tr(Str.unofficial), style: t.disclosure),
                        Text(context.tr(Str.translationNote), style: t.disclosure),
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        );
      }),
    ));
  }

  List<Widget> _credentials(BuildContext context, BankingRepository repo) {
    final t = context.t;
    return [
      AmanaTextField(label: context.tr(Str.username), controller: _user, textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.username], fieldKey: const ValueKey('username')),
      const SizedBox(height: Sp.lg),
      AmanaTextField(
        label: context.tr(Str.password), controller: _pass, obscure: true, revealToggle: true, textInputAction: TextInputAction.done, autofillHints: const [AutofillHints.password],
        onSubmitted: (_) => _submitCredentials(), error: _error, fieldKey: const ValueKey('password'),
      ),
      if (repo.signInAttemptsLeft < 3 && repo.signInAttemptsLeft > 0)
        Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text('${repo.signInAttemptsLeft} ${context.tr(Str.attemptsLeft)}', style: t.label.copyWith(color: context.c.warning))),
      const SizedBox(height: Sp.xl),
      AmanaButton(label: context.tr(Str.signInAction), onPressed: _submitCredentials, loading: _busy),
      if (repo.preferences.biometricEnabled) ...[
        const SizedBox(height: Sp.sm),
        AmanaButton(label: context.tr(Str.useBiometrics), variant: ButtonVariant.secondary, icon: LucideIcons.fingerprint, onPressed: _busy ? null : _biometric),
      ],
    ];
  }

  List<Widget> _otpView(BuildContext context) {
    final t = context.t;
    final unlock = _step == _Step.unlock;
    return [
      Text(unlock ? tl('Sign-in is locked after wrong attempts. Confirm it is you with a fingerprint (simulated) and the SMS code. You do not need to call anyone.') : context.tr(Str.otpBody), style: t.body.copyWith(color: context.c.muted)),
      const SizedBox(height: Sp.lg),
      _OtpBoxes(controller: _otp, focus: _otpFocus, error: _error != null, onChanged: (v) { if (_error != null) setState(() => _error = null); if (v.length == 6) _submitOtp(); }),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Semantics(liveRegion: true, child: Text(_error!, style: t.label.copyWith(color: context.c.error)))),
      const SizedBox(height: Sp.xl),
      AmanaButton(label: unlock ? tl('Unlock') : context.tr(Str.continueLabel), onPressed: _otp.text.length == 6 ? _submitOtp : null, loading: _busy),
      const SizedBox(height: Sp.sm),
      AmanaButton(label: context.tr(Str.back), variant: ButtonVariant.quiet, onPressed: () => setState(() { _step = _Step.credentials; _error = null; _otp.clear(); })),
    ];
  }
}

class _LangSwitch extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = context.app;
    return Semantics(
      container: true, label: context.tr(Str.language),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final l in Lang.values)
          Tappable(
            onTap: () => app.setLang(l), semanticLabel: l.native, selected: app.lang == l, radius: Rad.pill, minSize: 44, excludeSemantics: true,
            child: AnimatedContainer(
              duration: Motion.dur(context, Motion.fast),
              padding: const EdgeInsets.symmetric(horizontal: Sp.md, vertical: 6),
              decoration: BoxDecoration(color: app.lang == l ? c.onCard : Colors.transparent, borderRadius: Rad.rPill, border: Border.all(color: c.onCard.withValues(alpha: app.lang == l ? 1 : 0.4))),
              child: Text(l.short, style: context.t.label.copyWith(color: app.lang == l ? c.card : c.onCard, fontWeight: FontWeight.w600)),
            ),
          ),
      ]),
    );
  }
}

class _DemoHint extends StatelessWidget {
  const _DemoHint({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(Sp.md),
      decoration: BoxDecoration(color: c.primarySoft, borderRadius: Rad.rMd),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(LucideIcons.info, size: 16, color: c.onPrimarySoft),
        const SizedBox(width: Sp.sm),
        Expanded(child: Text(text, style: context.t.label.copyWith(color: c.onPrimarySoft))),
      ]),
    );
  }
}

/// Six boxes over ONE real text field, so paste, SMS autofill (oneTimeCode) and screen readers all work.
class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({required this.controller, required this.focus, required this.onChanged, required this.error});
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return AnimatedBuilder(
      animation: Listenable.merge([controller, focus]),
      builder: (context, _) {
        final v = controller.text;
        return Semantics(
          label: tl('Six digit code, {0} entered', [v.length]), textField: true,
          child: Stack(children: [
            Row(children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: Sp.sm),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 0.85,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rMd, border: Border.all(color: error ? c.error : (focus.hasFocus && i == v.length.clamp(0, 5) ? c.primary : c.outline), width: 1.5)),
                      child: Text(i < v.length ? v[i] : '', style: t.money(28, w: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ]),
            Positioned.fill(
              child: Opacity(
                opacity: 0.01,
                child: TextField(
                  key: const ValueKey('otp'), controller: controller, focusNode: focus, autofocus: false, keyboardType: TextInputType.number, maxLength: 6, autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)], onChanged: onChanged, enableInteractiveSelection: true,
                  decoration: const InputDecoration(counterText: '', border: InputBorder.none), style: const TextStyle(color: Colors.transparent), cursorColor: Colors.transparent,
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}
