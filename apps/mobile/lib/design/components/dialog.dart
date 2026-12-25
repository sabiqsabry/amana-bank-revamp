library;

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../motion.dart';
import '../theme.dart';
import '../tokens.dart';
import 'button.dart';

/// Centred confirm dialog. Two-step confirms, destructive actions. Returns true on confirm.
Future<bool> showAmanaDialog(BuildContext context, {required String title, required String body, required String confirmLabel, String? cancelLabel, bool destructive = false}) async {
  final r = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: context.c.scrim,
    transitionDuration: Motion.dur(context, Motion.base),
    pageBuilder: (ctx, a, b) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Sp.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Semantics(
              scopesRoute: true, namesRoute: true, label: title, explicitChildNodes: true,
              child: Container(
                padding: const EdgeInsets.all(Sp.xl),
                decoration: BoxDecoration(color: ctx.c.surface, borderRadius: Rad.rLg, border: Border.all(color: ctx.c.line)),
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Semantics(header: true, child: Text(title, style: ctx.t.h3)),
                    const SizedBox(height: Sp.sm),
                    Text(body, style: ctx.t.body.copyWith(color: ctx.c.muted)),
                    const SizedBox(height: Sp.xl),
                    AmanaButton(label: confirmLabel, variant: destructive ? ButtonVariant.destructive : ButtonVariant.primary, onPressed: () => Navigator.of(ctx).pop(true)),
                    const SizedBox(height: Sp.sm),
                    AmanaButton(label: cancelLabel ?? ctx.tr(Str.cancel), variant: ButtonVariant.quiet, onPressed: () => Navigator.of(ctx).pop(false)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, a, b, child) {
      final p = CurvedAnimation(parent: a, curve: Motion.ease);
      return FadeTransition(opacity: p, child: ctx.reduceMotion ? child : ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(p), child: child));
    },
  );
  return r ?? false;
}
