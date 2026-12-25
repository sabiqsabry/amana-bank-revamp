import 'dart:convert';
import 'dart:io';

import 'package:amana_refresh/design/tokens.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

String hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void main() {
  test('AmanaColors mirror shared/tokens.json', () {
    final j = jsonDecode(File('assets/shared/tokens.json').readAsStringSync()) as Map<String, dynamic>;
    for (final (mode, c) in [('light', AmanaColors.light), ('dark', AmanaColors.dark)]) {
      final m = (j['color'] as Map)[mode] as Map;
      final got = {'bg': c.bg, 'surface': c.surface, 'surfaceAlt': c.surfaceAlt, 'ink': c.ink, 'muted': c.muted, 'line': c.line, 'primary': c.primary, 'onPrimary': c.onPrimary,
        'primarySoft': c.primarySoft, 'onPrimarySoft': c.onPrimarySoft, 'profit': c.profit, 'profitSoft': c.profitSoft, 'warning': c.warning, 'warningSoft': c.warningSoft,
        'error': c.error, 'errorSoft': c.errorSoft, 'signal': c.signal, 'card': c.card, 'onCard': c.onCard, 'outline': c.outline};
      got.forEach((k, v) => expect(hex(v), (m[k] as String).toUpperCase(), reason: '$mode.$k'));
    }
  });
}
