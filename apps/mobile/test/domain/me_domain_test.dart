import 'package:amana_refresh/domain/hours.dart';
import 'package:amana_refresh/domain/me_rules.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:amana_refresh/domain/quiet_window.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('quiet window', () {
    final colombo = cityById('Colombo');
    final spans = quietSpans(colombo.times, 15);

    test('one span per prayer, ±15 minutes', () {
      expect(spans.length, 5);
      final dhuhr = spans.firstWhere((s) => s.prayer == 'dhuhr');
      expect(fromMinutes(dhuhr.startMin), '11:54');
      expect(fromMinutes(dhuhr.endMin), '12:24');
    });

    test('a profit notice inside the window is held until the window ends', () {
      final d = decideQuiet(kind: 'profit', alwaysDeliver: false, minute: toMinutes('12:05'), enabled: true, spans: spans);
      expect(d.held, isTrue);
      expect(fromMinutes(d.releaseAtMin!), '12:24');
      expect(d.reason, QuietReason.held);
    });

    test('fraud and security alerts ALWAYS pass, even in the middle of a window', () {
      for (final m in ['11:54', '12:09', '12:24']) {
        final d = decideQuiet(kind: 'security', alwaysDeliver: true, minute: toMinutes(m), enabled: true, spans: spans);
        expect(d.held, isFalse, reason: m);
        expect(d.reason, QuietReason.alwaysPasses);
      }
      // alwaysDeliver alone is enough, whatever the kind
      expect(decideQuiet(kind: 'payment', alwaysDeliver: true, minute: toMinutes('12:09'), enabled: true, spans: spans).held, isFalse);
    });

    test('outside a window or when switched off nothing is held', () {
      expect(decideQuiet(kind: 'profit', alwaysDeliver: false, minute: toMinutes('10:00'), enabled: true, spans: spans).reason, QuietReason.outside);
      expect(decideQuiet(kind: 'profit', alwaysDeliver: false, minute: toMinutes('12:05'), enabled: false, spans: spans).reason, QuietReason.off);
    });

    test('only chosen prayers count; cities differ; unknown city falls back to Colombo', () {
      final onlyIsha = quietSpans(colombo.times, 15, ['isha']);
      expect(onlyIsha.single.prayer, 'isha');
      expect(decideQuiet(kind: 'profit', alwaysDeliver: false, minute: toMinutes('12:05'), enabled: true, spans: onlyIsha).held, isFalse);
      expect(cityById('Jaffna').times['maghrib'], isNot(colombo.times['maghrib']));
      expect(cityById('nowhere').id, 'Colombo');
    });

    test('Colombo demo times match the shared calendar', () {
      expect(colombo.times, {'fajr': '04:58', 'dhuhr': '12:09', 'asr': '15:32', 'maghrib': '18:06', 'isha': '19:17'});
    });
  });

  group('opening hours', () {
    const text = 'Mon to Fri 9:00 to 16:00, Sat 9:00 to 13:00 (demo)';
    test('open, closed before opening, and next opening day', () {
      expect(openNow(text, 4, 9 * 60 + 30).open, isTrue);
      expect(openNow(text, 4, 9 * 60 + 30).closeMin, 16 * 60);
      expect(openNow(text, 4, 8 * 60).kind, 'opensToday');
      final fri = openNow(text, 5, 17 * 60);
      expect(fri.open, isFalse);
      expect(fri.nextDay, -1); // tomorrow (Saturday)
      final sat = openNow(text, 6, 14 * 60);
      expect(sat.kind, 'opensLater');
      expect(sat.nextDay, 1); // Monday (Sunday skipped)
    });
    test('24 hours and unknown', () {
      expect(openNow('24 hours', 0, 3).open, isTrue);
      expect(openNow('by appointment', 1, 600).known, isFalse);
    });
  });

  group('password rules', () {
    test('length over composition, paste friendly, no expiry rule', () {
      expect(checkNewPassword(current: 'old', next: 'correct horse battery', confirm: 'correct horse battery'), isEmpty);
      expect(checkNewPassword(current: 'old', next: 'short', confirm: 'short'), contains(PasswordProblem.tooShort));
      expect(checkNewPassword(current: '', next: 'correct horse battery', confirm: 'correct horse battery'), contains(PasswordProblem.currentMissing));
      expect(checkNewPassword(current: 'same-same-same-1', next: 'same-same-same-1', confirm: 'same-same-same-1'), contains(PasswordProblem.sameAsCurrent));
      expect(checkNewPassword(current: 'old', next: 'my demo password 12', confirm: 'my demo password 12'), contains(PasswordProblem.hasUsername));
      expect(checkNewPassword(current: 'old', next: 'correct horse battery', confirm: 'correct horse'), contains(PasswordProblem.mismatch));
      expect(checkNewPassword(current: 'old', next: 'a' * 129, confirm: 'a' * 129), contains(PasswordProblem.tooLong));
    });
  });

  group('limit rules', () {
    const set = LimitSet(perTxnMaxMinor: 50000000, dailyMaxMinor: 100000000, dailyUserMinor: 50000000, usedTodayMinor: 2500000);
    test('user limit: empty, negative, above bank max, zero allowed, below used warns', () {
      expect(checkUserLimit(null, set).problem, LimitProblem.empty);
      expect(checkUserLimit(-1, set).problem, LimitProblem.negative);
      expect(checkUserLimit(100000001, set).problem, LimitProblem.overBankMax);
      expect(checkUserLimit(100000000, set).ok, isTrue);
      expect(checkUserLimit(0, set).ok, isTrue);
      expect(checkUserLimit(1000000, set).alreadyUsedMinor, 2500000);
    });
    test('temporary increase must exceed the current limit within the bank max', () {
      expect(checkTemporaryIncrease(50000000, set).problem, LimitProblem.notAbove);
      expect(checkTemporaryIncrease(60000000, set).ok, isTrue);
      expect(checkTemporaryIncrease(100000001, set).problem, LimitProblem.overBankMax);
    });
  });

  group('abstract map', () {
    test('projection stays inside the box and spreading keeps pins tappable', () {
      final p = projectPoints([(6.9078, 79.8519), (6.8932, 79.8553), (6.9344, 79.8428), (6.9078, 79.8519)]);
      for (final q in p) {
        expect(q.x, inInclusiveRange(0, 100));
        expect(q.y, inInclusiveRange(0, 100));
      }
      final s = spreadPoints(p, minDist: 15);
      for (var i = 0; i < s.length; i++) {
        for (var j = i + 1; j < s.length; j++) {
          final d = ((s[i].x - s[j].x) * (s[i].x - s[j].x) + (s[i].y - s[j].y) * (s[i].y - s[j].y));
          expect(d, greaterThan(14 * 14), reason: '$i/$j');
        }
      }
    });
  });
}
