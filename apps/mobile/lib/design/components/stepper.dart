library;

import 'package:flutter/material.dart';

import '../motion.dart';
import '../theme.dart';
import '../tokens.dart';

/// "Step 2 of 4" as segments plus words. Used by multi-step money flows.
class StepperBar extends StatelessWidget {
  const StepperBar({super.key, required this.current, required this.labels});
  /// Zero-based.
  final int current;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Semantics(
      container: true, label: 'Step ${current + 1} of ${labels.length}: ${labels[current]}', excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: AnimatedContainer(duration: Motion.dur(context, Motion.base), curve: Motion.ease, height: 4, decoration: BoxDecoration(color: i <= current ? c.primary : c.line, borderRadius: Rad.rPill))),
          ],
        ]),
        const SizedBox(height: Sp.sm),
        Text('${current + 1} / ${labels.length}  ·  ${labels[current]}', style: t.label.copyWith(color: c.muted)),
      ]),
    );
  }
}
