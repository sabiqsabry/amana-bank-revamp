import 'dart:io';

import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/data/mock_banking_repository.dart';
import 'package:amana_refresh/domain/documents.dart';
import 'package:flutter_test/flutter_test.dart';

Future<MockBankingRepository> repo() async {
  final r = MockBankingRepository(latency: Duration.zero, jsonLoader: () async => File('assets/shared/mock-data.json').readAsString());
  await r.load();
  return r;
}

void main() {
  test('card controls, freeze and limits', () async {
    final r = await repo();
    final id = r.cards.first.id;
    await r.setCardControl(id, 'overseas', true);
    expect(r.card(id).controls.overseas, isTrue);
    await r.setCardFrozen(id, true);
    expect(r.card(id).frozen, isTrue);
    await r.setCardFrozen(id, false);
    expect(r.card(id).frozen, isFalse);
    await r.setCardLimits(id, atmDailyMinor: 5000000, posDailyMinor: 8000000);
    expect(r.card(id).limits.atmDailyUserMinor, 5000000);
    await expectLater(r.setCardLimits(id, atmDailyMinor: r.card(id).limits.atmDailyBankMaxMinor + 100), throwsA(isA<RepositoryException>().having((e) => e.code, 'code', 'over_bank_max')));
  });

  test('blockCard freezes for good and is remembered', () async {
    final r = await repo();
    final id = r.cards.first.id;
    expect(r.isCardBlocked(id), isFalse);
    await r.blockCard(id);
    expect(r.isCardBlocked(id), isTrue);
    expect(r.card(id).frozen, isTrue);
  });

  test('document requests are kept, idempotent and newest first', () async {
    final r = await repo();
    expect(r.docRequests, isEmpty);
    final a = await r.requestDocument(kind: DocKind.statement, accountId: 'acc-sav', period: '2026-11');
    final again = await r.requestDocument(kind: DocKind.statement, accountId: 'acc-sav', period: '2026-11');
    expect(again.id, a.id);
    final b = await r.requestDocument(kind: DocKind.balanceConfirmation, accountId: 'acc-sav', period: r.today.iso);
    expect(b.figures['balance'], r.account('acc-sav').balanceMinor);
    expect(r.docRequests.map((x) => x.id), [b.id, a.id]);
    final doc = await r.generateStatement('acc-sav', '2026-11');
    expect(doc.closingMinor - doc.openingMinor, doc.creditsMinor - doc.debitsMinor);
  });
}
