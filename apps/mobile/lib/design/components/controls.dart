library;

import 'package:flutter/material.dart';

import '../haptics.dart';
import '../motion.dart';
import '../theme.dart';
import '../tokens.dart';
import 'tappable.dart';

class SegmentItem<T> {
  const SegmentItem(this.value, this.label, {this.semanticLabel});
  final T value;
  final String label;
  final String? semanticLabel;
}

/// Segmented control with a sliding indicator (transform only), 44 px tall, tick haptic.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });
  final List<SegmentItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final idx = items.indexOfValue(value);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        height: 48,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: Rad.rMd,
          border: Border.all(color: c.line),
        ),
        child: LayoutBuilder(
          builder: (context, cons) {
            final w = cons.maxWidth / items.length;
            return Stack(
              children: [
                AnimatedPositionedDirectional(
                  duration: Motion.dur(context, Motion.fast),
                  curve: Motion.ease,
                  start: w * idx,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(Rad.md - 3),
                      border: Border.all(
                        color: c.outline.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final (i, it) in items.indexed)
                      Expanded(
                        child: Tappable(
                          onTap: () {
                            if (it.value != value) {
                              Haptics.tick();
                              onChanged(it.value);
                            }
                          },
                          semanticLabel: it.semanticLabel ?? it.label,
                          selected: i == idx,
                          radius: Rad.sm,
                          minSize: 42,
                          scale: 0.97,
                          excludeSemantics: true,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Text(
                                it.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.label.copyWith(
                                  color: i == idx ? c.ink : c.muted,
                                  fontWeight: i == idx
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

extension<T> on List<SegmentItem<T>> {
  int indexOfValue(T v) => indexWhere((e) => e.value == v).clamp(0, length - 1);
}

/// Custom switch: 52 x 32 visual in a 48 px hit area. Thumb moves by transform (no overshoot).
class AmanaSwitch extends StatelessWidget {
  const AmanaSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = Motion.dur(context, Motion.fast);
    return Semantics(
      container: true,
      toggled: value,
      enabled: onChanged != null,
      label: semanticLabel,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      // One labelled toggle node for assistive tech; the Tappable below is the visual/keyboard layer only.
      child: ExcludeSemantics(
        child: Tappable(
          isButton: false,
          excludeSemantics: true,
          minSize: 48,
          radius: Rad.pill,
          scale: 0.96,
          onTap: onChanged == null
              ? null
              : () {
                  Haptics.tick();
                  onChanged!(!value);
                },
          child: AnimatedContainer(
            duration: d,
            curve: Motion.ease,
            width: 52,
            height: 32,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? c.primary : c.surfaceAlt,
              borderRadius: Rad.rPill,
              border: Border.all(
                color: value ? c.primary : c.outline,
                width: 1.5,
              ),
            ),
            alignment: value
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: AnimatedContainer(
              duration: d,
              curve: Motion.ease,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? c.onPrimary : c.outline,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Title + subtitle + switch, one tappable row.
class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.divider = true,
  });
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divider
            ? Border(bottom: BorderSide(color: context.c.line))
            : null,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.sm),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.bodyStrong),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(subtitle!, style: t.labelMuted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Sp.md),
              AmanaSwitch(
                value: value,
                onChanged: onChanged,
                semanticLabel: title,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
