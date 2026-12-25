import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  test('Diminishing Musharaka: paying the due instalment marks it paid, promotes the next, debits the account, and is idempotent', () async {
    final r = await loadedRepo();
    await r.signInWithBiometrics();
    DiminishingMusharaka dm() => r.financing.whereType<DiminishingMusharaka>().first;
    final before = dm();
    final due = before.schedule.firstWhere((x) => x.state == InstalmentState.due);
    final acc = r.accounts.firstWhere((a) => a.id == 'acc-sav');
    final out = await r.payInstalment(financingId: before.id, instalmentNo: due.no, fromAccountId: 'acc-sav', idempotencyKey: 'k1');
    expect(out.status, OutcomeStatus.success);
    final after = dm();
    expect(after.schedule.firstWhere((x) => x.no == due.no).state, InstalmentState.paid);
    expect(after.schedule.firstWhere((x) => x.no == due.no + 1).state, InstalmentState.due);
    expect(after.current.instalmentsPaid, before.current.instalmentsPaid + 1);
    expect(after.current.customerShareBps, due.customerShareBpsAfter);
    expect(r.accounts.firstWhere((a) => a.id == 'acc-sav').balanceMinor, acc.balanceMinor - due.instalmentMinor);
    final again = await r.payInstalment(financingId: before.id, instalmentNo: due.no, fromAccountId: 'acc-sav', idempotencyKey: 'k1');
    expect(again.id, out.id);
    expect(r.accounts.firstWhere((a) => a.id == 'acc-sav').balanceMinor, acc.balanceMinor - due.instalmentMinor);
  });

  test('a future instalment cannot be paid out of turn', () async {
    final r = await loadedRepo();
    await r.signInWithBiometrics();
    final dm = r.financing.whereType<DiminishingMusharaka>().first;
    final upcoming = dm.schedule.firstWhere((x) => x.state == InstalmentState.upcoming);
    expect(() => r.payInstalment(financingId: dm.id, instalmentNo: upcoming.no, fromAccountId: 'acc-sav', idempotencyKey: 'k2'), throwsA(isA<RepositoryException>()));
  });

  test('Ijara: the due rental can be paid and the next one becomes due', () async {
    final r = await loadedRepo();
    await r.signInWithBiometrics();
    Ijara ij() => r.financing.whereType<Ijara>().first;
    final due = ij().schedule.firstWhere((x) => x.state == InstalmentState.due);
    await r.payInstalment(financingId: ij().id, instalmentNo: due.no, fromAccountId: 'acc-sav', idempotencyKey: 'k3');
    expect(ij().schedule.firstWhere((x) => x.no == due.no).state, InstalmentState.paid);
    expect(ij().schedule.firstWhere((x) => x.no == due.no + 1).state, InstalmentState.due);
  });

  test('purification posts a giving entry labelled Purification, separate from sadaqah', () async {
    final r = await loadedRepo();
    await r.signInWithBiometrics();
    final ch = r.charities.first;
    final out = await r.purify(charityId: ch.id, amountMinor: 12300, fromAccountId: 'acc-sav', idempotencyKey: 'k4');
    expect(out.status, OutcomeStatus.success);
    final txn = r.recentTransactions(limit: 500).firstWhere((x) => x.id == out.txnId);
    expect(txn.amount, -12300);
    expect(txn.meta.note, 'Purification');
  });

  test('term ratio rows read years as 12 months', () async {
    final r = await loadedRepo();
    expect(r.termRatios.where((x) => x.tenor.contains('year')).every((x) => x.months % 12 == 0), isTrue);
  });
}
