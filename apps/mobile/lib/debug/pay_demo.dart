/// Debug-only screenshot states for the Pay screens: `--dart-define=AMANA_DEMO=pay-<step>[|dark|130]`.
/// Steps: hub, send, amount, rails, review, otp, success, fail, unknown, bills, billpay, qr, payees, sched, own.
library;

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/app_state.dart';
import '../app/routes.dart';
import '../data/banking_repository.dart';
import '../data/mock_banking_repository.dart';
import '../domain/rules.dart';
import '../features/pay/pay_flow.dart';
import '../features/pay/review_screen.dart';

void payDemo(String demo, AppState state, MockBankingRepository repo) {
  final parts = demo.substring(4).split('|');
  final step = parts.first;
  if (parts.contains('dark')) state.setTheme(ThemeMode.dark);
  if (parts.contains('130')) state.setTextScale(TextScaleChoice.larger);
  WidgetsBinding.instance.addPostFrameCallback((_) => Future<void>.delayed(const Duration(seconds: 5), () async {
        final nav = AmanaApp.navigatorKey.currentState!;
        final ctx = nav.context;
        TransferDraft draft(String id, int amount, {String payee = 'pay-1', String? rail}) =>
            TransferDraft(id: id, kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: amount, payeeId: payee, preferredRail: rail, purpose: 'Family support');
        Future<void> settle(String id, TransferDraft d) async {
          PayFlow.setExtras(id, const PayExtras());
          final o = await PayFlow.authorise(repo, d, '123456');
          nav.pushNamed(Routes.result, arguments: o.id);
        }

        switch (step) {
          case 'hub':
            nav.pushNamed(Routes.payHub);
          case 'send':
            nav.pushNamed(Routes.transfer);
          case 'amount':
            nav.pushNamed(Routes.transfer, arguments: const TransferArgs(payeeId: 'pay-1', amountMinor: 2500000));
          case 'rails':
            nav.pushNamed(Routes.transfer, arguments: const TransferArgs(payeeId: 'pay-2', amountMinor: 61000000));
          case 'review':
            nav.pushNamed(Routes.review, arguments: draft('demo-review', 2500000));
          case 'otp':
            nav.pushNamed(Routes.review, arguments: draft('demo-otp', 2500000));
            await Future<void>.delayed(const Duration(milliseconds: 900));
            if (ctx.mounted) {
              // Same sheet the review screen opens.
              showAuthoriseDemo(AmanaApp.navigatorKey.currentContext!, draft('demo-otp', 2500000));
            }
          case 'success':
            await settle('demo-ok', draft('demo-ok', 2500000));
          case 'fail':
            repo.sim.failNext = true;
            await settle('demo-fail', draft('demo-fail', 2500000));
          case 'unknown':
            await settle('demo-unknown', draft('demo-unknown', 1300000));
          case 'bills':
            nav.pushNamed(Routes.bills);
          case 'billpay':
            nav.pushNamed(Routes.bills, arguments: 'bill-ceb');
          case 'qr':
            nav.pushNamed(Routes.qrScan);
          case 'payees':
            nav.pushNamed(Routes.payees);
          case 'sched':
            nav.pushNamed(Routes.scheduled);
          case 'own':
            nav.pushNamed(Routes.transfer, arguments: const TransferArgs(kind: TransferKind.own));
        }
      }));
}
