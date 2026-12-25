library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../domain/money.dart';
import '../../l10n/strings.dart';
import '../theme.dart';
import '../tokens.dart';
import 'tappable.dart';

/// Text field with a PERSISTENT label above it (no floating label), constant 1.5 px border,
/// error shown with an icon and words (never colour alone), paste/autofill friendly.
class AmanaTextField extends StatefulWidget {
  const AmanaTextField({
    super.key, required this.label, this.controller, this.hint, this.helper, this.error, this.obscure = false, this.keyboardType, this.textInputAction, this.autofillHints, this.onChanged,
    this.onSubmitted, this.enabled = true, this.focusNode, this.autofocus = false, this.inputFormatters, this.prefix, this.suffix, this.maxLength, this.textStyle, this.textAlign = TextAlign.start,
    this.maxLines = 1, this.revealToggle = false, this.fieldKey,
  });
  final String label;
  final TextEditingController? controller;
  final String? hint, helper, error;
  final bool obscure, enabled, autofocus, revealToggle;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged, onSubmitted;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix, suffix;
  final int? maxLength;
  final TextStyle? textStyle;
  final TextAlign textAlign;
  final int maxLines;
  final Key? fieldKey;

  @override
  State<AmanaTextField> createState() => _AmanaTextFieldState();
}

class _AmanaTextFieldState extends State<AmanaTextField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _reveal = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final hasError = widget.error != null;
    final border = hasError ? c.error : (_focus.hasFocus ? c.primary : c.outline);
    final obscured = widget.obscure && !_reveal;
    final toggle = widget.revealToggle
        ? Tappable(
            onTap: () => setState(() => _reveal = !_reveal),
            semanticLabel: _reveal ? context.tr(Str.hidePassword) : context.tr(Str.showPassword),
            radius: Rad.pill,
            child: SizedBox(width: 44, height: 44, child: Icon(_reveal ? LucideIcons.eyeOff : LucideIcons.eye, size: 20, color: c.muted)),
          )
        : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(bottom: Sp.xs), child: Text(widget.label, style: t.label)),
      AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsetsDirectional.only(start: Sp.md, end: Sp.xs),
        decoration: BoxDecoration(color: widget.enabled ? c.surface : c.surfaceAlt, borderRadius: Rad.rMd, border: Border.all(color: border, width: 1.5)),
        child: Row(children: [
          if (widget.prefix != null) Padding(padding: const EdgeInsetsDirectional.only(end: Sp.sm), child: widget.prefix),
          Expanded(
            child: TextField(
              key: widget.fieldKey,
              controller: widget.controller, focusNode: _focus, enabled: widget.enabled, autofocus: widget.autofocus, obscureText: obscured, keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction, autofillHints: widget.autofillHints, onChanged: widget.onChanged, onSubmitted: widget.onSubmitted, inputFormatters: widget.inputFormatters,
              maxLength: widget.maxLength, maxLines: widget.maxLines, textAlign: widget.textAlign, style: widget.textStyle ?? t.body, cursorColor: c.primary, enableSuggestions: !widget.obscure, autocorrect: !widget.obscure,
              decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: widget.hint, hintStyle: (widget.textStyle ?? t.body).copyWith(color: c.muted), counterText: '', contentPadding: const EdgeInsets.symmetric(vertical: Sp.md)),
            ),
          ),
          if (widget.suffix != null) widget.suffix!,
          ?toggle,
        ]),
      ),
      if (hasError)
        Padding(
          padding: const EdgeInsets.only(top: Sp.xs),
          child: Semantics(liveRegion: true, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 2), child: Icon(LucideIcons.circleAlert, size: 14, color: c.error)),
            const SizedBox(width: Sp.xs),
            Expanded(child: Text(widget.error!, style: t.label.copyWith(color: c.error))),
          ])),
        )
      else if (widget.helper != null)
        Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(widget.helper!, style: t.caption)),
    ]);
  }
}

/// Digits and one decimal point, max two decimals.
class MoneyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue neu) {
    final s = neu.text.replaceAll(',', '');
    if (s.isEmpty) return neu.copyWith(text: '');
    if (!RegExp(r'^\d{0,10}(\.\d{0,2})?$').hasMatch(s)) return old;
    return neu.copyWith(text: s);
  }
}

/// Big serif amount entry. Reports minor units. Shows "LKR" prefix, helper (e.g. available) and error.
class AmountField extends StatefulWidget {
  const AmountField({super.key, this.label = 'Amount', this.controller, this.onMinorChanged, this.error, this.helper, this.autofocus = false, this.focusNode});
  final String label;
  final TextEditingController? controller;
  final ValueChanged<int?>? onMinorChanged;
  final String? error, helper;
  final bool autofocus;
  final FocusNode? focusNode;
  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AmanaTextField(
      label: widget.label, controller: widget.controller, error: widget.error, helper: widget.helper, autofocus: widget.autofocus, focusNode: widget.focusNode,
      keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [MoneyInputFormatter()], hint: '0.00',
      textStyle: t.money(28, w: FontWeight.w600), prefix: Text(Money.currency, style: t.label.copyWith(color: context.c.muted)),
      onChanged: (v) => widget.onMinorChanged?.call(Money.parse(v)),
      fieldKey: const ValueKey('amount-field'),
    );
  }
}
