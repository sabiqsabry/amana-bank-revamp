import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/scope.dart';
import '../../design/components/rosette.dart';
import '../../design/components/tappable.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings.dart';

/// Wordmark and a rosette that draws in once. Skippable (tap anywhere or the Skip button). Reduced motion: a quick fade.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.hold = const Duration(milliseconds: 500)});
  final Duration hold;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _mark = AnimationController(vsync: this, duration: Motion.slow);
  Timer? _t;
  bool _done = false;

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    context.app.finishSplash();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t == null) {
      final reduce = Motion.reduce(context);
      _mark.duration = reduce ? Motion.reduced : Motion.slow;
      Future<void>.delayed(reduce ? Duration.zero : const Duration(milliseconds: 450), () { if (mounted) _mark.forward(); });
      _t = Timer(reduce ? const Duration(milliseconds: 900) : Motion.draw + const Duration(milliseconds: 450) + widget.hold, _finish);
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _mark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
      color: c.card,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: SafeArea(
          child: Stack(children: [
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                RosetteDraw(place: RosettePlace.authBackdrop, size: 176, color: c.onCard, opacity: 0.55, strokeWidth: 1.1),
                const SizedBox(height: Sp.xxl),
                FadeTransition(
                  opacity: CurvedAnimation(parent: _mark, curve: Motion.ease),
                  child: Column(children: [
                    Semantics(label: 'Amãna', image: true, child: Image.asset('assets/shared/brand/amana-wordmark-white.png', width: 220, filterQuality: FilterQuality.medium)),
                    const SizedBox(height: Sp.md),
                    Text(context.tr(Str.heldInTrust), style: t.h3.copyWith(color: c.onCard.withValues(alpha: 0.8), fontSize: 18)),
                  ]),
                ),
              ]),
            ),
            Positioned(
              left: 0, right: 0, bottom: Sp.lg,
              child: Column(children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.gutter), child: Text(context.tr(Str.unofficial), textAlign: TextAlign.center, style: t.disclosure.copyWith(color: c.onCard.withValues(alpha: 0.7)))),
                const SizedBox(height: Sp.sm),
                Tappable(onTap: _finish, semanticLabel: context.tr(Str.skip), radius: Rad.pill, child: Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.xl, vertical: 10), child: Text(context.tr(Str.skip), style: t.label.copyWith(color: c.onCard)))),
              ]),
            ),
          ]),
        ),
      ),
    ));
  }
}
