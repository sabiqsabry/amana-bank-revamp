/// Shared-axis page transitions (x axis): incoming slides 28 px and fades in, outgoing slides back
/// and fades out. Reduced motion: a crossfade only. iOS keeps an edge-swipe back gesture.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'motion.dart';

class AmanaPageTransitionsBuilder extends PageTransitionsBuilder {
  const AmanaPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    return AmanaSharedAxis(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      reduce: Motion.reduce(context),
      child: _EdgeBackGesture(route: route, enabled: defaultTargetPlatform == TargetPlatform.iOS && !route.isFirst && route.popGestureEnabled, child: child),
    );
  }
}

class AmanaSharedAxis extends StatelessWidget {
  const AmanaSharedAxis({super.key, required this.animation, required this.secondaryAnimation, required this.child, this.reduce = false, this.offset = 28});
  final Animation<double> animation, secondaryAnimation;
  final Widget child;
  final bool reduce;
  final double offset;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dir = rtl ? -1.0 : 1.0;
    final inFade = CurvedAnimation(parent: animation, curve: const Interval(0.0, 0.7, curve: Curves.linear));
    final inSlide = CurvedAnimation(parent: animation, curve: Motion.ease);
    final outFade = CurvedAnimation(parent: secondaryAnimation, curve: const Interval(0.0, 0.6, curve: Curves.linear));
    final outSlide = CurvedAnimation(parent: secondaryAnimation, curve: Motion.ease);
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: child,
      builder: (context, child) {
        final inOpacity = reduce ? animation.value : inFade.value;
        final outOpacity = 1 - (reduce ? secondaryAnimation.value : outFade.value);
        final dx = reduce ? 0.0 : dir * offset * (1 - inSlide.value) - dir * offset * 0.5 * outSlide.value;
        return Opacity(opacity: (inOpacity * outOpacity).clamp(0.0, 1.0), child: Transform.translate(offset: Offset(dx, 0), child: child));
      },
    );
  }
}

class _EdgeBackGesture extends StatefulWidget {
  const _EdgeBackGesture({required this.route, required this.enabled, required this.child});
  final PageRoute<dynamic> route;
  final bool enabled;
  final Widget child;
  @override
  State<_EdgeBackGesture> createState() => _EdgeBackGestureState();
}

class _EdgeBackGestureState extends State<_EdgeBackGesture> {
  // ignore: invalid_use_of_protected_member
  AnimationController? get _ctl => widget.route.controller;
  NavigatorState? _nav;
  bool _active = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Stack(children: [
      widget.child,
      PositionedDirectional(
        start: 0, top: 0, bottom: 0, width: 20,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onHorizontalDragStart: (_) {
            if (!widget.route.isCurrent || _ctl == null) return;
            _nav = widget.route.navigator;
            _nav?.didStartUserGesture();
            _active = true;
          },
          onHorizontalDragUpdate: (d) {
            if (!_active) return;
            final w = context.size?.width ?? 400;
            _ctl!.value -= (d.primaryDelta ?? 0) / w;
          },
          onHorizontalDragEnd: (d) {
            if (!_active) return;
            _active = false;
            final c = _ctl!;
            final v = d.velocity.pixelsPerSecond.dx / (context.size?.width ?? 400);
            final close = v.abs() > 1.0 ? v > 0 : c.value < 0.5;
            if (close) {
              _nav?.pop();
              if (c.isAnimating) c.animateBack(0.0, duration: Motion.base, curve: Motion.ease);
            } else {
              c.animateTo(1.0, duration: Motion.base, curve: Motion.ease);
            }
            _nav?.didStopUserGesture();
          },
          onHorizontalDragCancel: () {
            if (_active) {
              _active = false;
              _ctl?.animateTo(1.0, duration: Motion.base, curve: Motion.ease);
              _nav?.didStopUserGesture();
            }
          },
        ),
      ),
    ]);
  }
}

/// Pushes [page] with the shared-axis transition regardless of platform theme.
Route<T> amanaRoute<T>(Widget page, {RouteSettings? settings, bool fullscreenDialog = false}) =>
    MaterialPageRoute<T>(builder: (_) => page, settings: settings, fullscreenDialog: fullscreenDialog, maintainState: true);

