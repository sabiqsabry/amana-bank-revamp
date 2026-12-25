// Fails if Sinhala or Tamil lack anything English has: every `L10n(...)` constant in the string
// tables must carry si and ta in the right script, and every inline `tl('English')` literal in lib/
// must have a non-empty si and ta entry in `trData` with matching placeholders.
import 'dart:io';

import 'package:amana_refresh/l10n/tr.dart';
import 'package:amana_refresh/l10n/tr_data.dart';
import 'package:amana_refresh/domain/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

final _sinhala = RegExp(r'[\u0D80-\u0DFF]');
final _tamil = RegExp(r'[\u0B80-\u0BFF]');
final _ph = RegExp(r'\{\d+\}');

/// Reads one Dart string literal (adjacent literals are joined) at [i]; returns (value, endIndex).
(String, int) _readLiteral(String s, int i) {
  final buf = StringBuffer();
  var j = i;
  while (j < s.length) {
    while (j < s.length && ' \n\t'.contains(s[j])) {
      j++;
    }
    if (j >= s.length || (s[j] != "'" && s[j] != '"')) break;
    final q = s[j++];
    while (j < s.length && s[j] != q) {
      if (s[j] == r'\') {
        j++;
        final c = s[j];
        buf.write(c == 'n' ? '\n' : c);
        j++;
        continue;
      }
      buf.write(s[j++]);
    }
    j++;
  }
  return (buf.toString(), j);
}

List<File> _dartFiles(String dir) => Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();

void main() {
  test('every L10n constant has Sinhala and Tamil', () {
    const files = ['lib/l10n/strings.dart', 'lib/l10n/plan_strings.dart', 'lib/l10n/strings_me.dart', 'lib/features/accounts/acc_strings.dart'];
    const brand = {'appName', 'demo', 'chPush', 'chSms', 'brAtm', 'developedBy'};
    final problems = <String>[];
    var count = 0;
    for (final f in files) {
      final src = File(f).readAsStringSync();
      for (final m in RegExp(r'static const (\w+) = L10n\(').allMatches(src)) {
        var i = m.end;
        final lits = <String>[];
        while (true) {
          while (' \n\t'.contains(src[i])) {
            i++;
          }
          final (v, end) = _readLiteral(src, i);
          lits.add(v);
          i = end;
          while (' \n\t'.contains(src[i])) {
            i++;
          }
          if (src[i] == ',') {
            i++;
            while (' \n\t'.contains(src[i])) {
              i++;
            }
            if (src[i] == ')') break;
            continue;
          }
          break;
        }
        count++;
        final name = '$f:${m.group(1)}';
        if (lits.length < 3) {
          if (!brand.contains(m.group(1))) problems.add('$name has no si/ta');
          continue;
        }
        if (lits[1].isEmpty || lits[2].isEmpty) problems.add('$name empty translation');
        if (!_sinhala.hasMatch(lits[1]) && !brand.contains(m.group(1))) problems.add('$name si is not Sinhala: ${lits[1]}');
        if (!_tamil.hasMatch(lits[2]) && !brand.contains(m.group(1))) problems.add('$name ta is not Tamil: ${lits[2]}');
      }
    }
    expect(count, greaterThan(300));
    expect(problems, isEmpty);
  });

  test('every inline tl() literal in lib/ has Sinhala and Tamil with matching placeholders', () {
    final used = <String, String>{};
    final call = RegExp(r'\btl\(');
    for (final f in _dartFiles('lib')) {
      if (f.path.endsWith('l10n/tr.dart') || f.path.endsWith('l10n/tr_data.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in call.allMatches(src)) {
        final prev = m.start == 0 ? ' ' : src[m.start - 1];
        if (RegExp(r'\w').hasMatch(prev)) continue;
        var i = m.end;
        if (i >= src.length || (src[i] != "'" && src[i] != '"')) continue; // non-literal call, e.g. tl(variable)
        final (v, _) = _readLiteral(src, i);
        used[v] = f.path;
      }
    }
    expect(used.length, greaterThan(800));
    final missing = [for (final e in used.entries) if (!trData.containsKey(e.key)) '${e.value}: "${e.key}"'];
    expect(missing, isEmpty, reason: 'tl() literals without a Sinhala/Tamil entry in lib/l10n/tr_data.dart');
  });

  test('tr_data entries are well-formed', () {
    final problems = <String>[];
    trData.forEach((en, v) {
      final (si, ta) = v;
      if (si.trim().isEmpty || ta.trim().isEmpty) problems.add('empty: $en');
      final hasLetters = RegExp(r'[a-z]{3}').hasMatch(en);
      if (hasLetters && (!_sinhala.hasMatch(si) || !_tamil.hasMatch(ta))) problems.add('script: $en');
      final want = _ph.allMatches(en).map((m) => m[0]).toSet();
      for (final t in [si, ta]) {
        final got = _ph.allMatches(t).map((m) => m[0]).toSet();
        // A plural suffix placeholder (e.g. "pot{1}") may be dropped; nothing may be invented.
        if (!want.containsAll(got)) problems.add('placeholder: $en');
        if (want.difference(got).length > 1) problems.add('placeholder lost: $en');
      }
    });
    expect(problems, isEmpty);
  });

  test('tl() fills placeholders and falls back to English', () {
    Tr.lang = Lang.en;
    expect(tl('Instalment {0} paid. No late fee was charged.', [3]), 'Instalment 3 paid. No late fee was charged.');
    Tr.lang = Lang.si;
    expect(tl('Cancel it'), isNot('Cancel it'));
    expect(tl('Not in the table {0}', ['x']), 'Not in the table x');
    Tr.lang = Lang.en;
  });

  test('mock notifications translate even with amounts', () {
    Tr.lang = Lang.ta;
    final s = tlData('Rs 395,000.00 reached Amãna Savings.');
    expect(s, contains('LKR 395,000.00'));
    expect(_tamil.hasMatch(s), isTrue);
    Tr.lang = Lang.en;
  });
}
