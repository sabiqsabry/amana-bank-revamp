/// Bottom sheet with a spring settle, finger-tracking drag to dismiss, scrim, and max-width centring.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/rendering.dart';

import '../../l10n/strings.dart';
import '../haptics.dart';
import '../motion.dart';
import '../theme.dart';
import '../tokens.dart';
import 'tappable.dart';

Future<T?> showAmanaSheet<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = true, String? semanticLabel}) {
  return Navigator.of(context, rootNavigator: true).push<T>(_SheetRoute<T>(builder: builder, dismissible: dismissible, label: semanticLabel, themes: InheritedTheme.capture(from: context, to: Navigator.of(context, rootNavigator: true).context)));
}

class _SheetRoute<T> extends PopupRoute<T> {
  _SheetRoute({required this.builder, required this.dismissible, this.label, required this.themes});
  final WidgetBuilder builder;
  final bool dismissible;
  final String? label;
  final CapturedThemes themes;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 240);
  @override
  bool get barrierDismissible => dismissible;
  @override
  String? get barrierLabel => 'Dismiss';
  @override
  Color? get barrierColor => null;
  @override
  bool get maintainState => true;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return themes.wrap(Semantics(scopesRoute: true, namesRoute: true, label: label ?? 'Sheet', explicitChildNodes: true, child: _SheetHost(route: this, builder: builder)));
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) => child;
}

class _SheetHost extends StatefulWidget {
  const _SheetHost({required this.route, required this.builder});
  final _SheetRoute<dynamic> route;
  final WidgetBuilder builder;
  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  double _dragExtent = 0;
  double _height = 400;

  void _update(DragUpdateDetails d) {
    setState(() => _dragExtent = (_dragExtent + d.delta.dy).clamp(0.0, _height));
  }

  void _end(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dy;
    final close = widget.route.dismissible && (_dragExtent > _height * 0.4 || v > 700);
    if (close) {
      Haptics.light();
      Navigator.of(context).pop();
    } else {
      setState(() => _dragExtent = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final reduce = Motion.reduce(context);
    final anim = widget.route.animation!;
    final curved = CurvedAnimation(parent: anim, curve: Motion.ease, reverseCurve: Motion.exit);
    final mq = MediaQuery.of(context);
    return Stack(children: [
      // Scrim: fades with the route.
      Positioned.fill(
        child: FadeTransition(
          opacity: anim,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.route.dismissible ? () => Navigator.of(context).pop() : null,
            child: Semantics(label: 'Dismiss', button: widget.route.dismissible, excludeSemantics: true, child: ColoredBox(color: c.scrim)),
          ),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: kMaxContentWidth, maxHeight: mq.size.height * 0.92),
          child: AnimatedBuilder(
            animation: curved,
            builder: (context, child) {
              final p = curved.value;
              final dy = reduce ? 0.0 : (1 - p) * (_height + 40) + _dragExtent;
              return Opacity(opacity: reduce ? p.clamp(0.0, 1.0) : 1, child: Transform.translate(offset: Offset(0, dy), child: child));
            },
            child: _MeasureHeight(
              onHeight: (h) => _height = h,
              child: GestureDetector(
                onVerticalDragUpdate: _update,
                onVerticalDragEnd: _end,
                behavior: HitTestBehavior.translucent,
                child: Padding(padding: EdgeInsets.only(bottom: mq.viewInsets.bottom), child: widget.builder(context)),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _MeasureHeight extends SingleChildRenderObjectWidget {
  const _MeasureHeight({required this.onHeight, required super.child});
  final ValueChanged<double> onHeight;
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasure(onHeight);
  @override
  void updateRenderObject(BuildContext context, _RenderMeasure renderObject) => renderObject.onHeight = onHeight;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onHeight);
  ValueChanged<double> onHeight;
  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}

/// The visual shell of a sheet: surface, grab handle, optional serif title, close button, scrollable body.
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({super.key, this.title, required this.child, this.footer, this.padding = const EdgeInsets.fromLTRB(Sp.gutter, 0, Sp.gutter, Sp.lg), this.showClose = true});
  final String? title;
  final Widget child;
  final Widget? footer;
  final EdgeInsets padding;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Material ancestor so TextFields work inside sheets.
    return Material(
      type: MaterialType.transparency,
      child: Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(Rad.xl)), border: Border(top: BorderSide(color: c.line))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: Sp.sm),
        Container(width: 36, height: 4, decoration: BoxDecoration(color: c.outline.withValues(alpha: 0.5), borderRadius: Rad.rPill)),
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.gutter, Sp.sm, Sp.sm, 0),
          child: Row(children: [
            Expanded(child: title == null ? const SizedBox(height: 8) : Semantics(header: true, child: Text(title!, style: t.h3))),
            if (showClose)
              Tappable(onTap: () => Navigator.of(context).maybePop(), semanticLabel: context.tr(Str.close), radius: Rad.pill, minSize: 48, child: SizedBox(width: 48, height: 48, child: Icon(LucideIcons.x, size: 22, color: c.muted))),
          ]),
        ),
        Flexible(child: SingleChildScrollView(padding: padding, child: child)),
        if (footer != null) Padding(padding: EdgeInsets.fromLTRB(Sp.gutter, Sp.sm, Sp.gutter, Sp.lg + bottom), child: footer) else SizedBox(height: bottom),
      ]),
    ));
  }
}

void announce(BuildContext context, String message) => SemanticsService.sendAnnouncement(View.of(context), message, Directionality.of(context));
