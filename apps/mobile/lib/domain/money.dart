/// Money is ALWAYS integer minor units (LKR cents). No doubles anywhere.
library;

/// round(n / d), halves up; n >= 0, d > 0. Mirrors shared/finance.mjs.
int roundHalfUp(int n, int d) => (2 * n + d) ~/ (2 * d);

class Money {
  Money._();

  static const String currency = 'LKR';
  static const String minus = '\u2212';

  /// `1486935.42` style grouping of a non-negative minor amount: ("1,486,935", "42").
  static (String, String) parts(int minor) {
    final a = minor.abs();
    final major = a ~/ 100;
    final cents = (a % 100).toString().padLeft(2, '0');
    final s = major.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return (b.toString(), cents);
  }

  /// `LKR 1,486,935.42`; negative is `\u2212LKR 500.00`; [signed] adds `+` for positives.
  static String format(int minor, {bool code = true, bool signed = false}) {
    final (major, cents) = parts(minor);
    final sign = minor < 0 ? minus : (signed && minor > 0 ? '+' : '');
    return '$sign${code ? '$currency ' : ''}$major.$cents';
  }

  /// Whole-rupee display for compact places: `LKR 1,486,935`. Never rounds silently:
  /// use only where cents are explicitly irrelevant.
  static String formatWhole(int minor, {bool code = true}) {
    final (major, _) = parts(minor);
    return '${minor < 0 ? minus : ''}${code ? '$currency ' : ''}$major';
  }

  /// A mask used when balances are hidden. Same visual width class, no information.
  static const String mask = '\u2022\u2022\u2022\u2022\u2022\u2022';

  /// Parses user input like `1,500`, `1500.5`, `Rs 1,500.50` into minor units. Null if invalid.
  static int? parse(String input) {
    var s = input.trim().replaceAll(RegExp(r'lkr|rs\.?|\s', caseSensitive: false), '').replaceAll(',', '');
    if (s.isEmpty) return null;
    if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(s)) return null;
    final p = s.split('.');
    final major = int.parse(p[0]);
    final frac = p.length > 1 ? p[1].padRight(2, '0') : '00';
    return major * 100 + int.parse(frac);
  }

  /// Spoken form for semantics: "1,486,935 rupees and 42 cents".
  static String spoken(int minor) {
    final (major, cents) = parts(minor);
    final c = int.parse(cents);
    final neg = minor < 0 ? 'minus ' : '';
    return c == 0 ? '$neg$major rupees' : '$neg$major rupees and $c cents';
  }
}
