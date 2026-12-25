/// The navigation: five equal tabs (Home, Accounts, Pay, Plan, Me) in a floating glass capsule.
/// The glass treatment (blur, saturation, a bright top edge) is used here and nowhere else: material belongs to
/// the navigation layer, never to anything you have to read figures from. Wide screens get the same tabs as a rail.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings.dart';
import '../../l10n/tr.dart';

class DockItem {
  const DockItem(this.icon, this.label);
  final IconData icon;
  final String label;
}

List<DockItem> dockItems(BuildContext context) => [
      DockItem(LucideIcons.house, context.tr(Str.navHome)),
      DockItem(LucideIcons.wallet, context.tr(Str.navAccounts)),
      DockItem(LucideIcons.arrowLeftRight, context.tr(Str.navPay)),
      DockItem(LucideIcons.sprout, context.tr(Str.navPlan)),
      DockItem(LucideIcons.user, context.tr(Str.navMe)),
    ];

class AmanaDock extends StatelessWidget {
  const AmanaDock({super.key, required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  static const double barHeight = 64, gap = Sp.md;

  /// Space the dock takes from the bottom of the screen, so scroll views can clear it.
  static double heightOf(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final inset = MediaQuery.paddingOf(context).bottom;
    return barHeight + (scale - 1) * 20 + (inset > 0 ? inset : gap) + Sp.xs;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final inset = MediaQuery.paddingOf(context).bottom;
    final items = dockItems(context);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final h = barHeight + (scale - 1) * 20;
    final radius = BorderRadius.circular(h / 2);
    return Semantics(
      container: true, explicitChildNodes: true, label: tl('Main navigation'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(Sp.lg, 0, Sp.lg, inset > 0 ? inset : gap),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: DecoratedBox(
              decoration: BoxDecoration(borderRadius: radius, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? 0.5 : 0.14), blurRadius: 28, offset: const Offset(0, 10), spreadRadius: -6)]),
              child: ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.compose(outer: ImageFilter.blur(sigmaX: 22, sigmaY: 22), inner: const ColorFilter.matrix(_saturate)),
                  child: CustomPaint(
                    foregroundPainter: _Specular(h / 2, c.isDark),
                    child: ColoredBox(
                      color: c.surface.withValues(alpha: c.isDark ? 0.78 : 0.76),
                      child: SizedBox(
                        height: h,
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: LayoutBuilder(builder: (context, cons) {
                            final slot = cons.maxWidth / items.length;
                            return Stack(children: [
                              // the selected tab's lens slides between slots
                              AnimatedPositionedDirectional(
                                duration: Motion.dur(context, Motion.base), curve: Motion.ease,
                                start: slot * selected, top: 0, bottom: 0, width: slot,
                                child: DecoratedBox(decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(h))),
                              ),
                              Row(children: [
                                for (final (i, item) in items.indexed) SizedBox(width: slot, height: h - 10, child: _Item(item: item, index: i, selected: selected == i, onTap: () => onSelect(i))),
                              ]),
                            ]);
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1.8x saturation, so colour under the glass stays alive instead of turning grey.
const List<double> _saturate = [
  1.6295, -0.5720, -0.0575, 0, 0, //
  -0.1705, 1.2280, -0.0575, 0, 0, //
  -0.1705, -0.5720, 1.7425, 0, 0, //
  0, 0, 0, 1, 0,
];

/// The bright rim where light catches the top of a glass capsule.
class _Specular extends CustomPainter {
  _Specular(this.radius, this.dark);
  final double radius;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: dark ? 0.22 : 0.95), Colors.white.withValues(alpha: dark ? 0.03 : 0.25)]).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Specular o) => o.radius != radius || o.dark != dark;
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.index, required this.selected, required this.onTap});
  final DockItem item;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = selected ? c.onPrimarySoft : c.muted;
    return Tappable(
      onTap: () { if (!selected) Haptics.tick(); onTap(); },
      semanticLabel: tl('{0}, tab {1} of {2}', [item.label, index + 1, 5]), selected: selected, excludeSemantics: true, radius: Rad.pill, minSize: 48, scale: 0.94,
      child: SizedBox(
        width: double.infinity,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          Icon(item.icon, size: 22, color: color),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(item.label, maxLines: 1, style: context.t.caption.copyWith(color: color, fontSize: 11, fontWeight: selected ? FontWeight.w600 : FontWeight.w500))),
          ),
        ]),
      ),
    );
  }
}

/// Wide-screen rail: the same five tabs, hairline on the trailing edge.
class AmanaRail extends StatelessWidget {
  const AmanaRail({super.key, required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      container: true, explicitChildNodes: true, label: tl('Main navigation'),
      child: Container(
        width: 96,
        decoration: BoxDecoration(color: c.surface, border: Border(right: BorderSide(color: c.line))),
        padding: EdgeInsets.fromLTRB(Sp.sm, MediaQuery.paddingOf(context).top + Sp.xl, Sp.sm, MediaQuery.paddingOf(context).bottom + Sp.lg),
        child: SingleChildScrollView(
          child: Column(children: [
            for (final (i, item) in dockItems(context).indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: Sp.sm),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: selected == i ? c.primarySoft : Colors.transparent, borderRadius: Rad.rMd),
                  child: SizedBox(height: 64, child: _Item(item: item, index: i, selected: selected == i, onTap: () => onSelect(i))),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
