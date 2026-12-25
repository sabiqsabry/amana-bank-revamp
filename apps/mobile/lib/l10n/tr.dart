/// Inline translation helper. `tl('English text {0}', [arg])` returns the Sinhala or Tamil draft
/// from `tr_data.dart` when the app language is not English, otherwise the English text.
/// Placeholders `{0}`, `{1}` are filled in order. Missing entries fall back to English.
library;

import '../domain/l10n.dart';
import 'tr_data.dart';

abstract final class Tr {
  /// Set by AppState whenever the language changes.
  static Lang lang = Lang.en;
}

final RegExp _ph = RegExp(r'\{(\d+)\}');

String tl(String en, [List<Object?> args = const []]) {
  var s = en;
  if (Tr.lang != Lang.en) {
    final e = trData[en];
    if (e != null) s = Tr.lang == Lang.si ? e.$1 : e.$2;
  }
  if (args.isEmpty) return s;
  return s.replaceAllMapped(_ph, (m) {
    final i = int.parse(m[1]!);
    return i < args.length ? '${args[i]}' : m[0]!;
  });
}

final RegExp _amount = RegExp(r'(?:Rs|LKR) [\d,]+\.\d\d');

/// Translates mock-data text (notification titles and bodies) that carries amounts: amounts are lifted
/// into `{n}` placeholders, looked up, then put back as `LKR 1,234.00`. Unknown text stays English.
String tlData(String en) {
  final amounts = <String>[];
  final key = en.replaceAllMapped(_amount, (m) {
    amounts.add('LKR ${m[0]!.substring(m[0]!.indexOf(' ') + 1)}');
    return '{${amounts.length - 1}}';
  });
  return tl(key, amounts);
}
