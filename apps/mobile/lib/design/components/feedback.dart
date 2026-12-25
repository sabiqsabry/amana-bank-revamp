library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/strings.dart';
import '../motion.dart';
import '../theme.dart';
import '../tokens.dart';
import 'button.dart';
import 'rosette.dart';
import 'tappable.dart';

/// Static skeleton block in the shape of the content. Never shimmers (no looping animation on money screens).
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = Rad.xs});
  final double? width;
  final double height, radius;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: Container(width: width, height: height, decoration: BoxDecoration(color: context.c.surfaceAlt, borderRadius: BorderRadius.circular(radius))));
}

/// A skeleton ledger row (title, subtitle, figure).
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key, this.leading = false});
  final bool leading;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.md),
          child: Row(children: [
            if (leading) ...[const Skeleton(width: 40, height: 40, radius: 20), const SizedBox(width: Sp.md)],
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Skeleton(width: 160, height: 16), SizedBox(height: 8), Skeleton(width: 100, height: 12)])),
            const Skeleton(width: 84, height: 16),
          ]),
        ),
      );
}

/// What, why, one next step. The rosette sits behind the icon only, never behind text.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.body, this.icon = LucideIcons.sprout, this.actionLabel, this.onAction, this.compact = false});
  final String title, body;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Sp.xl, vertical: compact ? Sp.xl : Sp.xxxl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ExcludeSemantics(
          child: SizedBox(
            width: 112, height: 112,
            child: ClipRRect(
              borderRadius: Rad.rXl,
              child: RosetteBackdrop(place: RosettePlace.emptyState, opacity: 0.1, tile: 28, child: Center(child: Container(width: 52, height: 52, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle), child: Icon(icon, size: 24, color: c.onPrimarySoft)))),
            ),
          ),
        ),
        const SizedBox(height: Sp.lg),
        Semantics(header: true, child: Text(title, style: t.h3, textAlign: TextAlign.center)),
        const SizedBox(height: Sp.sm),
        Text(body, style: t.body.copyWith(color: c.muted), textAlign: TextAlign.center),
        if (actionLabel != null) ...[const SizedBox(height: Sp.xl), AmanaButton(label: actionLabel!, onPressed: onAction, expand: false, variant: ButtonVariant.secondary)],
      ]),
    );
  }
}

/// What happened, why, what to do. Keeps the user's input; retry is one tap.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, this.title, this.body, this.onRetry, this.compact = false});
  final String? title, body;
  final VoidCallback? onRetry;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Sp.xl, vertical: compact ? Sp.xl : Sp.xxxl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(color: c.errorSoft, shape: BoxShape.circle), child: Icon(LucideIcons.triangleAlert, size: 24, color: c.error)),
        const SizedBox(height: Sp.lg),
        Semantics(header: true, liveRegion: true, child: Text(title ?? context.tr(Str.loadFailedTitle), style: t.h3, textAlign: TextAlign.center)),
        const SizedBox(height: Sp.sm),
        Text(body ?? context.tr(Str.loadFailedBody), style: t.body.copyWith(color: c.muted), textAlign: TextAlign.center),
        if (onRetry != null) ...[const SizedBox(height: Sp.xl), AmanaButton(label: context.tr(Str.retry), onPressed: onRetry, expand: false, icon: LucideIcons.refreshCw)],
      ]),
    );
  }
}

enum BannerKind { info, warning, error, offline, success }

/// Inline banner. Icon + words, never colour alone. Offline is a banner kind.
class AmanaBanner extends StatelessWidget {
  const AmanaBanner({super.key, required this.text, this.kind = BannerKind.info, this.actionLabel, this.onAction, this.title});
  final String text;
  final String? title, actionLabel;
  final BannerKind kind;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final (bg, fg, icon) = switch (kind) {
      BannerKind.info => (c.primarySoft, c.onPrimarySoft, LucideIcons.info),
      BannerKind.warning => (c.warningSoft, c.warning, LucideIcons.triangleAlert),
      BannerKind.error => (c.errorSoft, c.error, LucideIcons.circleAlert),
      BannerKind.offline => (c.warningSoft, c.warning, LucideIcons.wifiOff),
      BannerKind.success => (c.profitSoft, c.profit, LucideIcons.circleCheck),
    };
    return Semantics(
      container: true, liveRegion: kind == BannerKind.offline || kind == BannerKind.error,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: Sp.md),
        decoration: BoxDecoration(color: bg, borderRadius: Rad.rMd),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 18, color: fg)),
          const SizedBox(width: Sp.md),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null) Text(title!, style: t.label.copyWith(color: fg, fontWeight: FontWeight.w600)),
            Text(text, style: t.label.copyWith(color: fg)),
          ])),
          if (actionLabel != null) Tappable(onTap: onAction, radius: Rad.sm, semanticLabel: actionLabel, excludeSemantics: true, child: Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.sm), child: Text(actionLabel!, style: t.label.copyWith(color: fg, fontWeight: FontWeight.w600, decoration: TextDecoration.underline)))),
        ]),
      ),
    );
  }
}

/// Transient message at the top of the screen. Announced to screen readers. Never the only record of money moving.
abstract final class AmanaToast {
  static OverlayEntry? _current;
  static Timer? _timer;

  static void show(BuildContext context, String message, {BannerKind kind = BannerKind.info, Duration duration = const Duration(seconds: 3)}) {
    _timer?.cancel();
    _current?.remove();
    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    entry = OverlayEntry(builder: (ctx) => _ToastView(message: message, kind: kind, onDone: () { if (_current == entry) { entry.remove(); _current = null; } }, duration: duration));
    _current = entry;
    overlay.insert(entry);
  }
}

class _ToastView extends StatefulWidget {
  const _ToastView({required this.message, required this.kind, required this.onDone, required this.duration});
  final String message;
  final BannerKind kind;
  final VoidCallback onDone;
  final Duration duration;
  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.base, reverseDuration: const Duration(milliseconds: 160));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _t = Timer(widget.duration, () async {
      if (!mounted) return;
      await _c.reverse();
      widget.onDone();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final reduce = Motion.reduce(context);
    final (fg, icon) = switch (widget.kind) {
      BannerKind.success => (c.profit, LucideIcons.circleCheck),
      BannerKind.error => (c.error, LucideIcons.circleAlert),
      BannerKind.warning || BannerKind.offline => (c.warning, LucideIcons.triangleAlert),
      BannerKind.info => (c.primary, LucideIcons.info),
    };
    final anim = CurvedAnimation(parent: _c, curve: Motion.ease);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + Sp.sm, left: Sp.lg, right: Sp.lg,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AnimatedBuilder(
            animation: anim,
            builder: (context, child) => Opacity(opacity: anim.value.clamp(0, 1), child: Transform.translate(offset: Offset(0, reduce ? 0 : -12 * (1 - anim.value)), child: child)),
            child: Semantics(
              liveRegion: true, label: widget.message,
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: Sp.md),
                  decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rMd, border: Border.all(color: c.outline.withValues(alpha: 0.5)), boxShadow: [BoxShadow(color: c.ink.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 4))]),
                  child: Row(children: [Icon(icon, size: 18, color: fg), const SizedBox(width: Sp.md), Expanded(child: Text(widget.message, style: context.t.label))]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
