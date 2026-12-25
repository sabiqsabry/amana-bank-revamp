/// Route table with typed helpers. Declarative, no router package. Every screen below is pushed on the
/// ROOT navigator (full screen, over the dock), except the five tabs which live in the main shell.
///
/// To add a route: add a path constant, a [RouteDef] in [table], and a typed helper.
library;

import 'package:flutter/material.dart';

import '../data/banking_repository.dart';
import '../design/page_transitions.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import '../features/accounts/account_detail_screen.dart';
import '../features/accounts/accounts_list_screen.dart';
import '../features/accounts/history_screen.dart';
import '../features/accounts/profit_statement_screen.dart';
import '../features/accounts/receipt_screen.dart';
import '../features/accounts/statements_screen.dart';
import '../features/cards/cards_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/me/about_screen.dart';
import '../features/me/branches_screen.dart';
import '../features/me/devices_screen.dart';
import '../features/me/help_screen.dart';
import '../features/me/fraud_screen.dart';
import '../features/me/licences_screen.dart';
import '../features/me/limits_screen.dart';
import '../features/me/me_hub_screen.dart';
import '../features/me/notification_settings_screen.dart';
import '../features/me/status_screens.dart';
import '../features/me/notifications_screen.dart';
import '../features/me/security_screen.dart';
import '../features/me/settings_screen.dart';
import '../features/pay/bills_screen.dart';
import '../features/pay/pay_hub_screen.dart';
import '../features/pay/payees_screen.dart';
import '../features/pay/qr_scan_screen.dart';
import '../features/pay/result_screen.dart';
import '../features/pay/review_screen.dart';
import '../features/pay/scheduled_screen.dart';
import '../features/pay/transfer_screen.dart';
import '../features/plan/financing_hub_screen.dart';
import '../features/plan/give_screen.dart';
import '../features/plan/ijara_screen.dart';
import '../features/plan/investment_detail_screen.dart';
import '../features/plan/investments_screen.dart';
import '../features/plan/murabaha_screen.dart';
import '../features/plan/musharaka_screen.dart';
import '../features/plan/plan_hub_screen.dart';
import '../features/plan/pot_detail_screen.dart';
import '../features/plan/pots_screen.dart';
import '../features/plan/zakat_screen.dart';

/// Optional pre-fill for the transfer flow.
class TransferArgs {
  const TransferArgs({this.kind = TransferKind.amana, this.payeeId, this.toAccountId, this.billAccountId, this.merchant, this.amountMinor});
  final TransferKind kind;
  final String? payeeId, toAccountId, billAccountId;
  final Merchant? merchant;
  final int? amountMinor;
}

class RouteDef {
  const RouteDef({required this.path, required this.feature, required this.title, required this.file, required this.build, this.demoArgs});
  final String path, feature, title, file;
  final Widget Function(Object? args) build;
  /// Sample arguments so index screens can link to every route. Null = takes none.
  final Object? Function(BankingRepository repo)? demoArgs;
}

abstract final class Routes {
  // ---- accounts
  static const accounts = '/accounts';
  static const accountDetail = '/accounts/detail';
  static const history = '/accounts/history';
  static const receipt = '/accounts/receipt';
  static const profitStatement = '/accounts/profit-statement';
  static const statements = '/accounts/statements';
  // ---- pay
  static const payHub = '/pay';
  static const transfer = '/pay/transfer';
  static const review = '/pay/review';
  static const result = '/pay/result';
  static const bills = '/pay/bills';
  static const qrScan = '/pay/scan';
  static const payees = '/pay/payees';
  static const scheduled = '/pay/scheduled';
  // ---- cards, insights
  static const cards = '/cards';
  static const insights = '/insights';
  // ---- plan
  static const plan = '/plan';
  static const zakat = '/plan/zakat';
  static const give = '/plan/give';
  static const pots = '/plan/pots';
  static const potDetail = '/plan/pots/detail';
  static const investments = '/plan/investments';
  static const investmentDetail = '/plan/investments/detail';
  static const financingHub = '/plan/financing';
  static const murabaha = '/plan/financing/murabaha';
  static const musharaka = '/plan/financing/musharaka';
  static const ijara = '/plan/financing/ijara';
  // ---- me
  static const me = '/me';
  static const notifications = '/me/notifications';
  static const security = '/me/security';
  static const devices = '/me/devices';
  static const limits = '/me/limits';
  static const settings = '/me/settings';
  static final help = '/me/help';
  static final branches = '/me/branches';
  static final about = '/me/about';
  static final notificationSettings = '/me/notifications/settings';
  static final fraud = '/me/help/fraud';
  static final licences = '/me/about/licences';
  static final status = '/status';

  static String _s(Object? a) => a as String;

  static final Map<String, RouteDef> table = {
    for (final r in <RouteDef>[
      RouteDef(path: accounts, feature: 'accounts', title: 'Accounts', file: 'accounts/accounts_list_screen.dart', build: (_) => AccountsListScreen()),
      RouteDef(path: accountDetail, feature: 'accounts', title: 'Account', file: 'accounts/account_detail_screen.dart', build: (a) => AccountDetailScreen(accountId: _s(a)), demoArgs: (r) => r.accounts.first.id),
      RouteDef(path: history, feature: 'accounts', title: 'History', file: 'accounts/history_screen.dart', build: (a) => HistoryScreen(accountId: a as String?)),
      RouteDef(path: receipt, feature: 'accounts', title: 'Receipt', file: 'accounts/receipt_screen.dart', build: (a) => ReceiptScreen(txnId: _s(a)), demoArgs: (r) => r.recentTransactions(limit: 1).first.id),
      RouteDef(path: profitStatement, feature: 'accounts', title: 'Profit statement', file: 'accounts/profit_statement_screen.dart', build: (a) => ProfitStatementScreen(accountId: a as String?)),
      RouteDef(path: statements, feature: 'accounts', title: 'Statements', file: 'accounts/statements_screen.dart', build: (a) => StatementsScreen(accountId: a as String?)),
      RouteDef(path: payHub, feature: 'pay', title: 'Pay', file: 'pay/pay_hub_screen.dart', build: (_) => PayHubScreen()),
      RouteDef(path: transfer, feature: 'pay', title: 'Send money', file: 'pay/transfer_screen.dart', build: (a) => TransferScreen(args: a as TransferArgs?)),
      RouteDef(path: review, feature: 'pay', title: 'Review', file: 'pay/review_screen.dart', build: (a) => ReviewScreen(draft: a as TransferDraft),
          demoArgs: (r) => TransferDraft(id: 'demo-draft', kind: TransferKind.amana, fromAccountId: 'acc-sav', amountMinor: 2500000, payeeId: r.payees.first.id)),
      RouteDef(path: result, feature: 'pay', title: 'Result', file: 'pay/result_screen.dart', build: (a) => ResultScreen(outcomeId: _s(a)), demoArgs: (_) => 'demo-draft'),
      RouteDef(path: bills, feature: 'pay', title: 'Pay a bill', file: 'pay/bills_screen.dart', build: (a) => BillsScreen(billAccountId: a as String?)),
      RouteDef(path: qrScan, feature: 'pay', title: 'Scan to pay', file: 'pay/qr_scan_screen.dart', build: (_) => QrScanScreen()),
      RouteDef(path: payees, feature: 'pay', title: 'Payees', file: 'pay/payees_screen.dart', build: (a) => PayeesScreen(pick: a == true)),
      RouteDef(path: scheduled, feature: 'pay', title: 'Scheduled', file: 'pay/scheduled_screen.dart', build: (_) => ScheduledScreen()),
      RouteDef(path: cards, feature: 'cards', title: 'Cards', file: 'cards/cards_screen.dart', build: (a) => CardsScreen(cardId: a as String?)),
      RouteDef(path: insights, feature: 'insights', title: 'Insights', file: 'insights/insights_screen.dart', build: (_) => InsightsScreen()),
      RouteDef(path: plan, feature: 'plan', title: 'Plan', file: 'plan/plan_hub_screen.dart', build: (_) => PlanHubScreen()),
      RouteDef(path: zakat, feature: 'plan', title: 'Zakat', file: 'plan/zakat_screen.dart', build: (_) => ZakatScreen()),
      RouteDef(path: give, feature: 'plan', title: 'Give', file: 'plan/give_screen.dart', build: (_) => GiveScreen()),
      RouteDef(path: pots, feature: 'plan', title: 'Pots', file: 'plan/pots_screen.dart', build: (_) => PotsScreen()),
      RouteDef(path: potDetail, feature: 'plan', title: 'Pot', file: 'plan/pot_detail_screen.dart', build: (a) => PotDetailScreen(potId: _s(a)), demoArgs: (r) => r.pots.first.id),
      RouteDef(path: investments, feature: 'plan', title: 'Investments', file: 'plan/investments_screen.dart', build: (_) => const InvestmentsScreen()),
      RouteDef(path: investmentDetail, feature: 'plan', title: 'Investment', file: 'plan/investment_detail_screen.dart', build: (a) => InvestmentDetailScreen(accountId: _s(a)), demoArgs: (r) => r.accounts.firstWhere((x) => x.isTerm).id),
      RouteDef(path: financingHub, feature: 'plan', title: 'Financing', file: 'plan/financing_hub_screen.dart', build: (_) => const FinancingHubScreen()),
      RouteDef(path: murabaha, feature: 'plan', title: 'Murabaha', file: 'plan/murabaha_screen.dart', build: (a) => MurabahaScreen(financingId: _s(a)), demoArgs: (r) => r.financing.whereType<Murabaha>().first.id),
      RouteDef(path: musharaka, feature: 'plan', title: 'Diminishing Musharaka', file: 'plan/musharaka_screen.dart', build: (a) => MusharakaScreen(financingId: _s(a)), demoArgs: (r) => r.financing.whereType<DiminishingMusharaka>().first.id),
      RouteDef(path: ijara, feature: 'plan', title: 'Ijara', file: 'plan/ijara_screen.dart', build: (a) => IjaraScreen(financingId: _s(a)), demoArgs: (r) => r.financing.whereType<Ijara>().first.id),
      RouteDef(path: me, feature: 'me', title: 'Me', file: 'me/me_hub_screen.dart', build: (_) => const MeHubScreen()),
      RouteDef(path: notifications, feature: 'me', title: 'Notifications', file: 'me/notifications_screen.dart', build: (_) => const NotificationsScreen()),
      RouteDef(path: security, feature: 'me', title: 'Security', file: 'me/security_screen.dart', build: (_) => const SecurityScreen()),
      RouteDef(path: devices, feature: 'me', title: 'Devices', file: 'me/devices_screen.dart', build: (_) => const DevicesScreen()),
      RouteDef(path: limits, feature: 'me', title: 'Limits', file: 'me/limits_screen.dart', build: (_) => const LimitsScreen()),
      RouteDef(path: settings, feature: 'me', title: 'Settings', file: 'me/settings_screen.dart', build: (_) => const SettingsScreen()),
      RouteDef(path: help, feature: 'me', title: 'Help', file: 'me/help_screen.dart', build: (_) => const HelpScreen()),
      RouteDef(path: branches, feature: 'me', title: 'Branches and ATMs', file: 'me/branches_screen.dart', build: (_) => const BranchesScreen()),
      RouteDef(path: about, feature: 'me', title: 'About', file: 'me/about_screen.dart', build: (_) => const AboutScreen()),
      RouteDef(path: notificationSettings, feature: 'me', title: 'Notification settings', file: 'me/notification_settings_screen.dart', build: (_) => const NotificationSettingsScreen()),
      RouteDef(path: fraud, feature: 'me', title: 'Suspected fraud', file: 'me/fraud_screen.dart', build: (_) => const FraudScreen()),
      RouteDef(path: status, feature: 'me', title: 'Status', file: 'me/status_screens.dart', build: (a) => StatusScreen(kind: a is StatusKind ? a : StatusKind.notFound), demoArgs: (_) => StatusKind.offline),
      RouteDef(path: licences, feature: 'me', title: 'Licences', file: 'me/licences_screen.dart', build: (_) => LicencesScreen()),
    ])
      r.path: r,
  };

  /// Used as `MaterialApp.onGenerateRoute`.
  static Route<dynamic>? generate(RouteSettings s) {
    final def = table[s.name];
    if (def == null) return null;
    return amanaRoute<dynamic>(def.build(s.arguments), settings: s);
  }

  /// Routes of one feature (for index screens and tests).
  static List<RouteDef> ofFeature(String feature) => table.values.where((r) => r.feature == feature).toList();

  // ------------------------------------------------------------------ typed helpers
  static Future<T?> _go<T>(BuildContext c, String path, [Object? args]) => Navigator.of(c, rootNavigator: true).pushNamed<T>(path, arguments: args);
  static Future<T?> _swap<T>(BuildContext c, String path, [Object? args]) => Navigator.of(c, rootNavigator: true).pushReplacementNamed<T, dynamic>(path, arguments: args);

  static Future<void> toAccounts(BuildContext c) => _go(c, accounts);
  static Future<void> toAccountDetail(BuildContext c, String accountId) => _go(c, accountDetail, accountId);
  static Future<void> toHistory(BuildContext c, {String? accountId}) => _go(c, history, accountId);
  static Future<void> toReceipt(BuildContext c, String txnId) => _go(c, receipt, txnId);
  static Future<void> toProfitStatement(BuildContext c, {String? accountId}) => _go(c, profitStatement, accountId);
  static Future<void> toStatements(BuildContext c, {String? accountId}) => _go(c, statements, accountId);
  static Future<void> toPayHub(BuildContext c) => _go(c, payHub);
  static Future<void> toTransfer(BuildContext c, {TransferArgs? args}) => _go(c, transfer, args);
  static Future<void> toReview(BuildContext c, TransferDraft draft) => _go(c, review, draft);
  /// Replaces the review screen so Back from the result does not return to a spent draft.
  static Future<void> toResult(BuildContext c, String outcomeId, {bool replace = true}) => replace ? _swap(c, result, outcomeId) : _go(c, result, outcomeId);
  static Future<void> toBills(BuildContext c, {String? billAccountId}) => _go(c, bills, billAccountId);
  static Future<void> toQrScan(BuildContext c) => _go(c, qrScan);
  /// With [pick] true the screen pops with the chosen [Payee].
  static Future<Payee?> toPayees(BuildContext c, {bool pick = false}) => _go<Payee>(c, payees, pick ? true : null);
  static Future<void> toScheduled(BuildContext c) => _go(c, scheduled);
  static Future<void> toCards(BuildContext c, {String? cardId}) => _go(c, cards, cardId);
  static Future<void> toInsights(BuildContext c) => _go(c, insights);
  static Future<void> toPlan(BuildContext c) => _go(c, plan);
  static Future<void> toZakat(BuildContext c) => _go(c, zakat);
  static Future<void> toGive(BuildContext c) => _go(c, give);
  static Future<void> toPots(BuildContext c) => _go(c, pots);
  static Future<void> toPotDetail(BuildContext c, String potId) => _go(c, potDetail, potId);
  static Future<void> toInvestments(BuildContext c) => _go(c, investments);
  static Future<void> toInvestmentDetail(BuildContext c, String accountId) => _go(c, investmentDetail, accountId);
  static Future<void> toFinancingHub(BuildContext c) => _go(c, financingHub);
  static Future<void> toMurabaha(BuildContext c, String financingId) => _go(c, murabaha, financingId);
  static Future<void> toMusharaka(BuildContext c, String financingId) => _go(c, musharaka, financingId);
  static Future<void> toIjara(BuildContext c, String financingId) => _go(c, ijara, financingId);
  /// Opens the right financing screen for any [Financing].
  static Future<void> toFinancing(BuildContext c, Financing f) => switch (f) {
        Murabaha() => toMurabaha(c, f.id),
        DiminishingMusharaka() => toMusharaka(c, f.id),
        Ijara() => toIjara(c, f.id),
      };
  static Future<void> toMe(BuildContext c) => _go(c, me);
  static Future<void> toNotifications(BuildContext c) => _go(c, notifications);
  static Future<void> toSecurity(BuildContext c) => _go(c, security);
  static Future<void> toDevices(BuildContext c) => _go(c, devices);
  static Future<void> toLimits(BuildContext c) => _go(c, limits);
  static Future<void> toSettings(BuildContext c) => _go(c, settings);
  static Future<void> toHelp(BuildContext c) => _go(c, help);
  static Future<void> toBranches(BuildContext c) => _go(c, branches);
  static Future<void> toAbout(BuildContext c) => _go(c, about);
  static Future<void> toNotificationSettings(BuildContext c) => _go(c, notificationSettings);
  static Future<void> toFraud(BuildContext c) => _go(c, fraud);
  static Future<void> toLicences(BuildContext c) => _go(c, licences);
  static Future<void> toStatus(BuildContext c, StatusKind kind) => _go(c, status, kind);

  /// Where a notification link (`screen`, `id`) should go. Unknown screens are ignored.
  static Future<void> fromNotificationLink(BuildContext c, String screen, String? id) async {
    switch (screen) {
      case 'transaction':
        if (id != null) return toReceipt(c, id);
      case 'financing':
        if (id != null) {
          final f = AppRouteLookup.financing?.call(id);
          if (f != null) return toFinancing(c, f);
        }
        return toFinancingHub(c);
      case 'account':
        if (id != null) return toAccountDetail(c, id);
      case 'card':
        return toCards(c);
      case 'devices':
        return toDevices(c);
      case 'security':
        return toSecurity(c);
    }
  }
}

/// Hook so [Routes.fromNotificationLink] can resolve financing ids without a repository parameter.
/// Set once by the app root.
abstract final class AppRouteLookup {
  static Financing? Function(String id)? financing;
}

// Re-export sanity: rooms used by the shell.
Widget buildRoom(int index) => switch (index) {
      0 => SizedBox.shrink(),
      1 => AccountsListScreen(),
      2 => const PayHubScreen(),
      3 => const PlanHubScreen(),
      _ => const MeHubScreen(),
    };
