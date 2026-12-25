/// Page scaffold with a large serif title that collapses into a compact bar. No Material AppBar.
library;

import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl, RefreshIndicatorMode;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/strings.dart';
import '../haptics.dart';
import '../theme.dart';
import '../tokens.dart';
import '../type.dart';
import 'tappable.dart';

class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key, required this.title, this.slivers, this.child, this.actions = const [], this.leading, this.onRefresh, this.subtitle, this.bottom, this.showBack, this.controller,
    this.padding = const EdgeInsets.fromLTRB(Sp.gutter, 0, Sp.gutter, Sp.xl), this.largeTitle = true, this.banner,
  });
  final String title;
  final String? subtitle;
  /// Either [slivers] (already padded by you) or [child] (padded box adapter).
  final List<Widget>? slivers;
  final Widget? child;
  final List<Widget> actions;
  final Widget? leading;
  final Future<void> Function()? onRefresh;
  /// Pinned below the header (e.g. a filter bar).
  final Widget? bottom;
  final bool? showBack;
  final ScrollController? controller;
  final EdgeInsets padding;
  final bool largeTitle;
  /// Optional banner above content (offline).
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final canPop = showBack ?? Navigator.of(context).canPop();
    final top = MediaQuery.paddingOf(context).top;
    final bodySlivers = <Widget>[
      if (banner != null) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(Sp.gutter, 0, Sp.gutter, Sp.md), child: banner)),
      if (slivers != null) ...slivers! else SliverToBoxAdapter(child: Padding(padding: padding, child: child)),
    ];
    return ColoredBox(
      color: c.bg,
      child: LayoutBuilder(builder: (context, cons) {
        final side = ((cons.maxWidth - kMaxContentWidth) / 2).clamp(0.0, double.infinity);
        // Measure the real title (and subtitle) at the current text scale so the large header is exactly as
        // tall as its content: no empty band above it, and no clipping at 130 % or 200 %.
        final textWidth = (cons.maxWidth - 2 * side - 2 * Sp.gutter).clamp(40.0, double.infinity);
        final scaler = MediaQuery.textScalerOf(context);
        final lead = leading ?? (canPop ? const _BackButton() : null);
        final root = lead == null && actions.isEmpty;
        double measure(String text, TextStyle style, int lines) {
          final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: Directionality.of(context), textScaler: scaler, maxLines: lines)..layout(maxWidth: textWidth);
          final h = tp.height;
          tp.dispose();
          return h;
        }
        final subStyle = context.t.h3.copyWith(fontSize: 14, fontFamily: Fonts_ui, fontWeight: FontWeight.w400);
        final largeH = largeTitle ? measure(title, context.t.h1, 2) + (subtitle == null ? 0 : measure(subtitle!, subStyle, 2) + 2) : 0.0;
        return CustomScrollView(
          controller: controller,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _TitleDelegate(title: title, subtitle: subtitle, top: top, largeTitle: largeTitle, largeH: largeH, root: root, side: side, leading: lead, actions: actions, colors: c, textStyleLarge: context.t.h1, textStyleSmall: context.t.h3.copyWith(fontSize: 18)),
            ),
            if (onRefresh != null) AmanaRefreshSliver(onRefresh: onRefresh!),
            if (bottom != null) SliverToBoxAdapter(child: bottom),
            SliverPadding(padding: EdgeInsets.symmetric(horizontal: side), sliver: SliverMainAxisGroup(slivers: bodySlivers)),
            // Clear whatever floats over the bottom of the screen (the tab bar in the shell, the home indicator elsewhere).
            SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom)),
          ],
        );
      }),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();
  @override
  Widget build(BuildContext context) => Tappable(
        onTap: () => Navigator.of(context).maybePop(),
        semanticLabel: context.tr(Str.back), radius: Rad.pill, minSize: 48,
        child: SizedBox(width: 48, height: 48, child: Icon(LucideIcons.chevronLeft, size: 24, color: context.c.ink)),
      );
}

class _TitleDelegate extends SliverPersistentHeaderDelegate {
  _TitleDelegate({required this.title, required this.subtitle, required this.top, required this.largeTitle, required this.largeH, required this.root, required this.side, required this.leading, required this.actions, required this.colors, required this.textStyleLarge, required this.textStyleSmall});
  final String title;
  final String? subtitle;
  final double top, side;
  final bool largeTitle, root;
  final double largeH;
  final Widget? leading;
  final List<Widget> actions;
  final AmanaColors colors;
  final TextStyle textStyleLarge, textStyleSmall;

  static const double bar = 56;
  /// How far the large title can collapse. Pages with a back button or actions keep that 56 px row and the
  /// large title sits under it. Root pages have nothing in the row, so the large title takes its place.
  double get _large => !largeTitle ? 0 : (root ? math.max(16.0, largeH + 20 - bar + 8) : largeH + 14);

  @override
  double get minExtent => top + bar;
  @override
  double get maxExtent => top + bar + _large;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final p = _large == 0 ? 1.0 : (shrinkOffset / _large).clamp(0.0, 1.0);
    final c = colors;
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(color: c.bg, border: Border(bottom: BorderSide(color: p >= 1 ? c.line : Colors.transparent))),
      padding: EdgeInsets.only(top: top, left: side, right: side),
      child: Stack(children: [
        // compact bar
        SizedBox(
          height: bar,
          child: Row(children: [
            if (leading != null) leading! else const SizedBox(width: Sp.gutter),
            Expanded(child: Opacity(opacity: Curves.easeOut.transform(((p - 0.5) * 2).clamp(0.0, 1.0)), child: ExcludeSemantics(child: Text(title, style: textStyleSmall, maxLines: 1, overflow: TextOverflow.ellipsis)))),
            ...actions,
            const SizedBox(width: Sp.sm),
          ]),
        ),
        // large title
        if (largeTitle)
          Positioned(
            left: Sp.gutter, right: Sp.gutter, bottom: root ? null : 8, top: root ? 10 : null,
            child: Opacity(
              opacity: (1 - p * 1.4).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, -8 * p),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Semantics(header: true, child: Text(title, style: textStyleLarge, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, style: textStyleSmall.copyWith(fontSize: 14, fontFamily: Fonts_ui, color: c.muted, fontWeight: FontWeight.w400))),
                ]),
              ),
            ),
          )
        else
          Positioned.fill(child: Semantics(header: true, child: const SizedBox.shrink())),
      ]),
    );
  }

  @override
  bool shouldRebuild(_TitleDelegate o) => o.title != title || o.largeH != largeH || o.root != root || o.subtitle != subtitle || o.top != top || o.side != side || o.colors != colors || o.leading != leading || o.actions != actions || o.textStyleLarge != textStyleLarge;
}

// ignore: constant_identifier_names
const Fonts_ui = Fonts.ui;

/// Compact icon button for header actions (44+ px, labelled).
class HeaderAction extends StatelessWidget {
  const HeaderAction({super.key, required this.icon, required this.label, required this.onTap, this.badge = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool badge;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tappable(
      onTap: onTap, semanticLabel: label, radius: Rad.pill, minSize: 48,
      child: SizedBox(width: 48, height: 48, child: Stack(alignment: Alignment.center, children: [
        Icon(icon, size: 22, color: c.ink),
        if (badge) Positioned(top: 11, right: 11, child: Container(width: 9, height: 9, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle, border: Border.all(color: c.bg, width: 1.5)))),
      ])),
    );
  }
}

/// Pull-to-refresh sliver with our own indicator (thin ring in the primary colour). Tick haptic on arm.
class AmanaRefreshSliver extends StatelessWidget {
  const AmanaRefreshSliver({super.key, required this.onRefresh});
  final Future<void> Function() onRefresh;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return CupertinoSliverRefreshControl(
      onRefresh: () async {
        Haptics.tick();
        await onRefresh();
      },
      builder: (context, mode, pulled, trigger, indicator) => Center(
        child: Opacity(
          opacity: (pulled / trigger).clamp(0.0, 1.0),
          child: SizedBox(
            width: 22, height: 22,
            child: CircularProgressIndicator(strokeWidth: 2, value: mode == RefreshIndicatorMode.refresh || mode == RefreshIndicatorMode.armed ? null : (pulled / trigger).clamp(0.0, 1.0), valueColor: AlwaysStoppedAnimation(c.primary)),
          ),
        ),
      ),
    );
  }
}
