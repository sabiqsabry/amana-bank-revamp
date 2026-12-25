import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/domain/rules.dart';
import 'package:amana_refresh/features/pay/pay_flow.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  TransferDraft draft(String id, int amount, {String payee = 'pay-1', String? rail}) =>
      TransferDraft(id: id, kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: amount, payeeId: payee, preferredRail: rail);

  test('success moves money once and charges the rail fee', () async {
    final r = await loadedRepo();
    final before = r.account('acc-sav').balanceMinor;
    final o = await r.authorise(draft('t1', 100000), otp: '123456');
    expect(o.status, OutcomeStatus.success);
    expect(r.account('acc-sav').balanceMinor, before - 100000 - 2500);
  });
  test('idempotent: authorising the same draft twice does not move money twice', () async {
    final r = await loadedRepo();
    await r.authorise(draft('t2', 100000), otp: '123456');
    final mid = r.account('acc-sav').balanceMinor;
    final again = await r.authorise(draft('t2', 100000), otp: '123456');
    expect(again.status, OutcomeStatus.success);
    expect(r.account('acc-sav').balanceMinor, mid);
  });
  test('insufficient funds is a problem on the quote and an error on authorise', () async {
    final r = await loadedRepo();
    final d = draft('t3', 49000000);
    expect(r.quote(d).problems.map((p) => p.code), contains('insufficient'));
    expect(() => r.authorise(d, otp: '123456'), throwsA(isA<RepositoryException>()));
    expect(r.outcome('t3'), isNull);
  });
  test('over the per-payment limit', () async {
    final r = await loadedRepo();
    final q = r.quote(draft('t4', 700000000)); // LKR 7,000,000, above the raised per-payment limit
    expect(q.problems.map((p) => p.code), anyOf(contains('txn_max'), contains('rail_max')));
  });
  test('wrong OTP sends nothing', () async {
    final r = await loadedRepo();
    final before = r.account('acc-sav').balanceMinor;
    await expectLater(() => r.authorise(draft('t5', 100000), otp: '000000'), throwsA(isA<RepositoryException>().having((e) => e.code, 'code', 'invalid_otp')));
    expect(r.account('acc-sav').balanceMinor, before);
    expect(r.outcome('t5'), isNull);
  });
  test('LKR 13,000.00 to another bank is an unknown result, retry returns the same outcome, check resolves it', () async {
    final r = await loadedRepo();
    final o = await r.authorise(draft('t6', 1300000), otp: '123456');
    expect(o.isUnknown, isTrue);
    expect(o.message, contains('Do not retry yet'));
    final bal = r.account('acc-sav').balanceMinor;
    final retry = await r.authorise(draft('t6', 1300000), otp: '123456');
    expect(retry.isUnknown, isTrue);
    expect(r.account('acc-sav').balanceMinor, bal);
    final c = await r.checkOutcome('t6');
    expect(c.status, OutcomeStatus.success);
  });
  test('simulated failure moves nothing and a fresh draft id can be tried again', () async {
    final r = await loadedRepo();
    final before = r.account('acc-sav').balanceMinor;
    r.sim.failNext = true;
    final d = draft('t7', 100000);
    final o = await r.authorise(d, otp: '123456');
    expect(o.status, OutcomeStatus.failed);
    expect(r.account('acc-sav').balanceMinor, before);
    final d2 = PayFlow.redraft(r, d);
    expect(d2.id, isNot(d.id));
    expect((await r.authorise(d2, otp: '123456')).status, OutcomeStatus.success);
  });
  test('recurring: the one-off is swapped for a monthly instruction', () async {
    final r = await loadedRepo();
    final n = r.scheduled.length;
    final d = TransferDraft(id: 't8', kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: 100000, payeeId: 'pay-1', scheduleOn: r.today.addDays(10));
    PayFlow.setExtras('t8', const PayExtras(recurringDay: 5));
    await PayFlow.authorise(r, d, '123456');
    expect(r.scheduled.length, n + 1);
    expect(r.scheduled.last.name, startsWith('Monthly to'));
  });
}
