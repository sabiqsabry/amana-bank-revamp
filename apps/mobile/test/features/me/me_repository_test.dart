import 'dart:io';

import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/data/mock_banking_repository.dart';
import 'package:amana_refresh/domain/rules.dart';
import 'package:flutter_test/flutter_test.dart';

Future<MockBankingRepository> repo() async {
  final r = MockBankingRepository(latency: Duration.zero, jsonLoader: () async => File('assets/shared/mock-data.json').readAsString());
  await r.load();
  return r;
}

void main() {
  test('devices: rename any device, revoke another, never the current one', () async {
    final r = await repo();
    await r.renameDevice('dev-web', '  Office laptop ');
    expect(r.devices.firstWhere((d) => d.id == 'dev-web').name, 'Office laptop');
    await expectLater(r.renameDevice('dev-web', '   '), throwsA(isA<RepositoryException>()));
    await expectLater(r.renameDevice('dev-web', 'x' * 41), throwsA(isA<RepositoryException>()));

    await r.revokeDevice('dev-web');
    final gone = r.devices.firstWhere((d) => d.id == 'dev-web');
    expect(gone.revokedOn, '2026-12-24');
    expect(gone.trusted, isFalse);
    await expectLater(r.revokeDevice('dev-phone'), throwsA(isA<RepositoryException>().having((e) => e.code, 'code', 'current_device')));
  });

  test('temporary limit increase needs the OTP, is above the limit, within the bank maximum, and can end', () async {
    final r = await repo();
    final before = r.limit(LimitKey.bills);
    await expectLater(r.requestTemporaryIncrease(LimitKey.bills, before.dailyUserMinor + 100, otp: '000000'), throwsA(isA<RepositoryException>().having((e) => e.code, 'code', 'invalid_otp')));
    await expectLater(r.requestTemporaryIncrease(LimitKey.bills, before.dailyMaxMinor + 1, otp: '123456'), throwsA(isA<RepositoryException>().having((e) => e.code, 'code', 'over_bank_max')));
    await expectLater(r.requestTemporaryIncrease(LimitKey.bills, before.dailyUserMinor, otp: '123456'), throwsA(isA<RepositoryException>()));
    expect(r.limit(LimitKey.bills).dailyUserMinor, before.dailyUserMinor);

    await r.requestTemporaryIncrease(LimitKey.bills, 60000000, otp: '123456');
    expect(r.limit(LimitKey.bills).dailyUserMinor, 60000000);
    expect(r.tempIncreases[LimitKey.bills]!.previousMinor, before.dailyUserMinor);
    // a second raise keeps the ORIGINAL limit to return to
    await r.requestTemporaryIncrease(LimitKey.bills, 70000000, otp: '123456');
    expect(r.tempIncreases[LimitKey.bills]!.previousMinor, before.dailyUserMinor);

    await r.endTemporaryIncrease(LimitKey.bills);
    expect(r.limit(LimitKey.bills).dailyUserMinor, before.dailyUserMinor);
    expect(r.tempIncreases, isEmpty);
  });

  test('quiet window persists and reset restores demo data', () async {
    final r = await repo();
    await r.setQuietWindow(r.preferences.quietWindow.copyWith(enabled: false, city: 'Kandy'));
    expect(r.preferences.quietWindow.city, 'Kandy');
    await r.renameDevice('dev-web', 'Renamed');
    await r.requestTemporaryIncrease(LimitKey.bills, 60000000, otp: '123456');
    await r.resetDemoData();
    expect(r.preferences.quietWindow.city, 'Colombo');
    expect(r.devices.firstWhere((d) => d.id == 'dev-web').name, 'Chrome on macOS');
    expect(r.tempIncreases, isEmpty);
  });

  test('sign-in history includes one blocked attempt', () async {
    final r = await repo();
    expect(r.signInHistory.where((e) => !e.ok).length, 1);
  });
}
