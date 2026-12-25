import 'dart:io';

import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/data/mock_banking_repository.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:amana_refresh/domain/rules.dart';
import 'package:flutter_test/flutter_test.dart';

Future<MockBankingRepository> repo() async {
  final r = MockBankingRepository(latency: Duration.zero, jsonLoader: () async => File('assets/shared/mock-data.json').readAsString());
  await r.load();
  return r;
}

TransferDraft draft(String id, int amt, {TransferKind kind = TransferKind.otherBank, String payee = 'pay-1', String from = 'acc-sav'}) =>
    TransferDraft(id: id, kind: kind, fromAccountId: from, amountMinor: amt, payeeId: payee);

void main() {
  test('loads and totals match accounts', () async {
    final r = await repo();
    expect(r.accounts.length, 3);
    expect(r.totalBalanceMinor, r.accounts.fold<int>(0, (a, b) => a + b.balanceMinor));
    expect(r.today.iso, '2026-12-24');
  });

  test('sign-in: wrong password counts attempts, then locks; unlock restores', () async {
    final r = await repo();
    await expectLater(r.signIn('demo', 'x'), throwsA(isA<AuthException>().having((e) => e.attemptsLeft, 'left', 2)));
    await expectLater(r.signIn('demo', 'x'), throwsA(isA<AuthException>()));
    await expectLater(r.signIn('demo', 'x'), throwsA(isA<AuthException>().having((e) => e.locked, 'locked', true)));
    await r.unlockAccount('123456');
    await r.signIn('demo', 'demo1234');
    await expectLater(r.verifyOtp('000000'), throwsA(isA<AuthException>()));
    await r.verifyOtp('123456');
    expect(r.isAuthenticated, isTrue);
  });

  test('transfer success moves money, charges fee, updates limit', () async {
    final r = await repo();
    final before = r.account('acc-sav').balanceMinor;
    final o = await r.authorise(draft('t1', 100000), otp: '123456');
    expect(o.status, OutcomeStatus.success);
    final fee = o.quote.feeMinor;
    expect(r.account('acc-sav').balanceMinor, before - 100000 - fee);
    expect(r.limit(LimitKey.otherBank).usedTodayMinor, 2500000 + 100000);
  });

  test('idempotent: same draft id never moves money twice', () async {
    final r = await repo();
    await r.authorise(draft('t2', 100000), otp: '123456');
    final mid = r.account('acc-sav').balanceMinor;
    await r.authorise(draft('t2', 100000), otp: '123456');
    expect(r.account('acc-sav').balanceMinor, mid);
  });

  test('insufficient funds and limit exceeded are rejected', () async {
    final r = await repo();
    await expectLater(r.authorise(draft('t3', 99999999999, kind: TransferKind.own, payee: ''), otp: '123456'), throwsA(isA<RepositoryException>()));
    // LKR 7,000,000: above the other-bank per-payment limit (raised to LKR 5,000,000 for the RTGS range, as on the web).
    final q = r.quote(draft('t4', 700000000));
    expect(q.ok, isFalse);
    expect(q.problems.map((p) => p.code), anyOf(contains('daily_limit'), contains('txn_max'), contains('rail_max')));
  });

  test('wrong OTP moves nothing', () async {
    final r = await repo();
    final before = r.account('acc-sav').balanceMinor;
    await expectLater(r.authorise(draft('t5', 100000), otp: '000000'), throwsA(isA<RepositoryException>().having((e) => e.code, 'code', 'invalid_otp')));
    expect(r.account('acc-sav').balanceMinor, before);
  });

  test('unknown result: held, then resolved by checkOutcome; no double spend', () async {
    final r = await repo();
    final before = r.account('acc-sav').balanceMinor;
    final o = await r.authorise(draft('t6', 1300000), otp: '123456');
    expect(o.status, OutcomeStatus.unknown);
    expect(o.message, contains('Do not retry yet'));
    expect(r.account('acc-sav').balanceMinor, before);
    expect(r.account('acc-sav').holdsMinor, greaterThan(0));
    final done = await r.checkOutcome('t6');
    expect(done.status, OutcomeStatus.success);
    expect(r.account('acc-sav').balanceMinor, before - 1300000 - o.quote.feeMinor);
  });

  test('payees CRUD and pots', () async {
    final r = await repo();
    final p = await r.addPayee(const NewPayee(name: 'Test Person', nickname: 'Tester', bankName: 'Sampath Bank', branch: 'Fort', accountNumber: '123456789012'));
    expect(r.payees.any((x) => x.id == p.id), isTrue);
    await r.deletePayee(p.id);
    expect(r.payees.any((x) => x.id == p.id), isFalse);
    final potsTotal = r.account('acc-sav').potsTotalMinor;
    await r.contributeToPot('pot-eid', 100000);
    expect(r.account('acc-sav').potsTotalMinor, potsTotal + 100000);
    expect(r.account('acc-sav').freeToSpendMinor, r.account('acc-sav').availableMinor - r.account('acc-sav').potsTotalMinor);
  });

  test('murabaha overdue instalment can be paid', () async {
    final r = await repo();
    final m = r.financing.whereType<Murabaha>().first;
    expect(m.overdueCount, 1);
    final o = await r.payInstalment(financingId: m.id, instalmentNo: 12, fromAccountId: 'acc-cur', idempotencyKey: 'i1');
    expect(o.status, OutcomeStatus.success);
    expect((r.financingById(m.id) as Murabaha).overdueCount, 0);
  });

  test('query filters and paginates', () async {
    final r = await repo();
    final page = await r.queryTransactions(const TxnQuery(limit: 10, direction: DirectionFilter.credit));
    expect(page.items.length, 10);
    expect(page.items.every((t) => t.amount > 0), isTrue);
    expect(page.hasMore, isTrue);
  });
}
