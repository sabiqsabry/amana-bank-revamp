import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/button.dart';
import '../../design/components/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/strings.dart';
import '../home/home_screen.dart';
import 'amana_dock.dart';

/// Five tabs (Home, Accounts, Pay, Plan, Me) under a floating glass bar, and the idle-session guard.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  bool _sheetOpen = false;
  late final app = context.app;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      app.startSession();
      app.addListener(_onApp);
    });
  }

  @override
  void dispose() {
    app.removeListener(_onApp);
    super.dispose();
  }

  void _onApp() {
    if (app.warning && !_sheetOpen && mounted) _showWarning();
  }

  Future<void> _showWarning() async {
    _sheetOpen = true;
    final stay = await showAmanaSheet<bool>(context, dismissible: false, semanticLabel: context.tr(Str.sessionWarnTitle), builder: (_) => _IdleSheet(app: app));
    _sheetOpen = false;
    if (stay == true) {
      app.staySignedIn();
    } else if (mounted) {
      Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
      app.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.app;
    final wide = context.wide;
    final rooms = IndexedStack(index: a.room, children: [
      const HomeScreen(),
      buildRoom(1),
      buildRoom(2),
      buildRoom(3),
      buildRoom(4),
    ]);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => a.touch(),
      child: ColoredBox(
        color: context.c.bg,
        child: wide
            ? Row(children: [
                AmanaRail(selected: a.room, onSelect: a.goToRoom),
                Expanded(child: rooms),
              ])
            // The bar floats over the content so there is something for the glass to refract; each room
            // is told about the covered area through its bottom padding.
            : Stack(children: [
                Positioned.fill(
                  child: Builder(builder: (context) {
                    final mq = MediaQuery.of(context);
                    return MediaQuery(data: mq.copyWith(padding: mq.padding.copyWith(bottom: AmanaDock.heightOf(context))), child: rooms);
                  }),
                ),
                Positioned(left: 0, right: 0, bottom: 0, child: AmanaDock(selected: a.room, onSelect: a.goToRoom)),
              ]),
      ),
    );
  }
}

class _IdleSheet extends StatefulWidget {
  const _IdleSheet({required this.app});
  final dynamic app;
  @override
  State<_IdleSheet> createState() => _IdleSheetState();
}

class _IdleSheetState extends State<_IdleSheet> {
  Timer? _t;
  int _left = 30;

  @override
  void initState() {
    super.initState();
    final at = widget.app.warnAt as DateTime?;
    _left = at == null ? 30 : at.difference(DateTime.now()).inSeconds.clamp(0, 600);
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left = (_left - 1).clamp(0, 600));
      if (_left == 0) {
        _t?.cancel();
        if (mounted) Navigator.of(context).pop(false);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return SheetScaffold(
      title: context.tr(Str.sessionWarnTitle),
      showClose: false,
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        AmanaButton(label: context.tr(Str.staySignedIn), onPressed: () => Navigator.of(context).pop(true)),
        const SizedBox(height: Sp.sm),
        AmanaButton(label: context.tr(Str.signOut), variant: ButtonVariant.quiet, onPressed: () => Navigator.of(context).pop(false)),
      ]),
      child: Semantics(
        liveRegion: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr(Str.sessionWarnBody), style: t.body),
          const SizedBox(height: Sp.md),
          Text('$_left s', style: t.money(36)),
        ]),
      ),
    );
  }
}
