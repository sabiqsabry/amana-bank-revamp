/// One family (DESIGN.md §Type): IBM Plex Sans for words and figures, Plex Mono for references,
/// Noto Sans Sinhala/Tamil with generous leading. Hierarchy comes from size and weight.
library;

import 'package:flutter/material.dart';

import '../domain/l10n.dart';

abstract final class Fonts {
  static const ui = 'IBMPlexSans';
  static const display = ui;
  static const money = ui;
  static const mono = 'IBMPlexMono';
  static const si = 'NotoSansSinhala';
  static const ta = 'NotoSansTamil';

  static List<String> fallback(Lang l) => switch (l) {
        Lang.si => const [si, ta, ui],
        Lang.ta => const [ta, si, ui],
        Lang.en => const [si, ta],
      };
}

/// Pixel sizes from tokens.
abstract final class TypeScale {
  static const double caption = 12, label = 14, body = 16, lead = 18, h3 = 18, h2 = 22, h1 = 32, balance = 48;
}

class AmanaText {
  const AmanaText(this.lang, this.ink, this.muted);
  final Lang lang;
  final Color ink, muted;

  bool get _indic => lang != Lang.en;
  double _h(double en) => _indic ? (en < 1.6 ? 1.65 : en) : en;

  TextStyle _ui(double size, {FontWeight w = FontWeight.w400, Color? color, double? height, double letter = 0}) => TextStyle(
        fontFamily: _indic ? Fonts.fallback(lang).first : Fonts.ui, fontFamilyFallback: [Fonts.ui, ...Fonts.fallback(lang)], fontSize: size, fontWeight: w,
        color: color ?? ink, height: _h(height ?? 1.4), letterSpacing: letter, leadingDistribution: TextLeadingDistribution.even,
      );

  TextStyle _display(double size, {Color? color, double? height}) => TextStyle(
        fontFamily: Fonts.display, fontFamilyFallback: Fonts.fallback(lang), fontSize: size, fontWeight: FontWeight.w600, color: color ?? ink,
        height: _h(height ?? 1.15), letterSpacing: _indic ? 0 : -size * (size >= 28 ? 0.025 : 0.012), leadingDistribution: TextLeadingDistribution.even,
      );

  /// Titles: 32 / 22 / 18.
  TextStyle get h1 => _display(TypeScale.h1);
  TextStyle get h2 => _display(TypeScale.h2);
  TextStyle get h3 => _display(TypeScale.h3, height: 1.25);
  /// UI sizes: 18 / 16 / 14 / 12.
  TextStyle get lead => _ui(TypeScale.lead, height: 1.45);
  TextStyle get body => _ui(TypeScale.body, height: 1.5);
  TextStyle get bodyStrong => _ui(TypeScale.body, w: FontWeight.w500, height: 1.5);
  TextStyle get label => _ui(TypeScale.label, w: FontWeight.w500, height: 1.35);
  TextStyle get labelMuted => _ui(TypeScale.label, color: muted, height: 1.35);
  TextStyle get caption => _ui(TypeScale.caption, color: muted, height: 1.35);
  TextStyle get captionStrong => _ui(TypeScale.caption, w: FontWeight.w600, height: 1.35, letter: 0.2);
  /// Disclosure copy gets its own quiet style, never below 12.
  TextStyle get disclosure => _ui(TypeScale.caption, color: muted, height: 1.45);
  TextStyle get button => _ui(TypeScale.body, w: FontWeight.w600, height: 1.2);
  TextStyle get mono => TextStyle(fontFamily: Fonts.mono, fontSize: TypeScale.label, color: muted, height: 1.4);

  /// Tabular lining numerals for every money figure.
  TextStyle money(double size, {Color? color, FontWeight w = FontWeight.w600}) => TextStyle(
        fontFamily: Fonts.money, fontFamilyFallback: Fonts.fallback(lang), fontSize: size, fontWeight: w, color: color ?? ink, height: 1.15,
        fontFeatures: const [FontFeature.tabularFigures(), FontFeature.liningFigures()], letterSpacing: size >= 28 ? -size * 0.025 : 0, leadingDistribution: TextLeadingDistribution.even,
      );
  TextStyle get balance => money(TypeScale.balance, w: FontWeight.w600);
  /// Tabular figures in UI text (Plex digits are already tabular).
  TextStyle get figure => _ui(TypeScale.body, w: FontWeight.w500, height: 1.3).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
