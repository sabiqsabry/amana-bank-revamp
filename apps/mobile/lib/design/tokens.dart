/// Design tokens. Values mirror shared/tokens.json (test/design/tokens_test.dart guards drift).
/// Features NEVER use raw hex: read colours from `context.c`.
library;

import 'package:flutter/material.dart';

@immutable
class AmanaColors extends ThemeExtension<AmanaColors> {
  const AmanaColors({
    required this.bg, required this.surface, required this.surfaceAlt, required this.ink, required this.muted, required this.line, required this.primary, required this.onPrimary,
    required this.primarySoft, required this.onPrimarySoft, required this.profit, required this.profitSoft, required this.warning, required this.warningSoft, required this.error,
    required this.errorSoft, required this.signal, required this.card, required this.onCard, required this.outline, required this.isDark,
  });

  final Color bg, surface, surfaceAlt, ink, muted, line, primary, onPrimary, primarySoft, onPrimarySoft, profit, profitSoft, warning, warningSoft, error, errorSoft, signal, card, onCard, outline;
  final bool isDark;

  static const light = AmanaColors(
    bg: Color(0xFFF4F3F7),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEDEBF2),
    ink: Color(0xFF17121F),
    muted: Color(0xFF5F5869),
    line: Color(0xFFE5E2EB),
    primary: Color(0xFF662D91),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFF1EAF8),
    onPrimarySoft: Color(0xFF4A1F6B),
    profit: Color(0xFF0A6647),
    profitSoft: Color(0xFFE0F1EA),
    warning: Color(0xFF8A4B00),
    warningSoft: Color(0xFFFAEBD2),
    error: Color(0xFFB3261E),
    errorSoft: Color(0xFFFAE3E1),
    signal: Color(0xFFFFBC00),
    card: Color(0xFF3D1862),
    onCard: Color(0xFFFFFFFF),
    outline: Color(0xFF837C8F), isDark: false,
  );

  static const dark = AmanaColors(
    bg: Color(0xFF0E0B13),
    surface: Color(0xFF19151F),
    surfaceAlt: Color(0xFF242030),
    ink: Color(0xFFF4F1F8),
    muted: Color(0xFFABA4B7),
    line: Color(0xFF2D2838),
    primary: Color(0xFFC29DEB),
    onPrimary: Color(0xFF1C0B2E),
    primarySoft: Color(0xFF2C1E3F),
    onPrimarySoft: Color(0xFFE6D5F8),
    profit: Color(0xFF5ED1A2),
    profitSoft: Color(0xFF12301F),
    warning: Color(0xFFF2B35A),
    warningSoft: Color(0xFF3A2808),
    error: Color(0xFFFF8F86),
    errorSoft: Color(0xFF3E1714),
    signal: Color(0xFFFFBC00),
    card: Color(0xFF2C1247),
    onCard: Color(0xFFFFFFFF),
    outline: Color(0xFF837A94), isDark: true,
  );

  /// Scrim behind sheets.
  Color get scrim => isDark ? const Color(0xB3000000) : const Color(0x661F1429);
  /// Hairline at 6-10 % of ink, for rosette tiling.
  Color rosette([double opacity = 0.08]) => primary.withValues(alpha: opacity);

  @override
  AmanaColors copyWith() => this;
  @override
  AmanaColors lerp(ThemeExtension<AmanaColors>? other, double t) {
    if (other is! AmanaColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AmanaColors(
      bg: l(bg, other.bg), surface: l(surface, other.surface), surfaceAlt: l(surfaceAlt, other.surfaceAlt), ink: l(ink, other.ink), muted: l(muted, other.muted), line: l(line, other.line),
      primary: l(primary, other.primary), onPrimary: l(onPrimary, other.onPrimary), primarySoft: l(primarySoft, other.primarySoft), onPrimarySoft: l(onPrimarySoft, other.onPrimarySoft),
      profit: l(profit, other.profit), profitSoft: l(profitSoft, other.profitSoft), warning: l(warning, other.warning), warningSoft: l(warningSoft, other.warningSoft), error: l(error, other.error),
      errorSoft: l(errorSoft, other.errorSoft), signal: l(signal, other.signal), card: l(card, other.card), onCard: l(onCard, other.onCard), outline: l(outline, other.outline), isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Spacing scale (4 px grid).
abstract final class Sp {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32, xxxl = 48;
  /// Horizontal page gutter.
  static const double gutter = 20;
}

/// Radii. Concentric: inner = outer - padding.
abstract final class Rad {
  static const double xs = 8, sm = 12, md = 16, lg = 20, xl = 28, pill = 999;
  static BorderRadius get rXs => BorderRadius.circular(xs);
  static BorderRadius get rSm => BorderRadius.circular(sm);
  static BorderRadius get rMd => BorderRadius.circular(md);
  static BorderRadius get rLg => BorderRadius.circular(lg);
  static BorderRadius get rXl => BorderRadius.circular(xl);
  static BorderRadius get rPill => BorderRadius.circular(pill);
}

/// Minimum interactive size (44 pt iOS floor; we use 48 for primary controls).
const double kTap = 44;

/// Widest content column; wider screens centre it (tablet-friendly).
const double kMaxContentWidth = 640;
