/// Feature-local glue for the money pipeline (payee, amount, review, authorise, result).
/// Holds what a [TransferDraft] cannot carry (recurring rules, who to label), builds fresh idempotency keys,
/// and wraps `repo.authorise` so a recurring instruction replaces the one-off the repository creates.
library;

import '../../data/banking_repository.dart';
import '../../domain/rules.dart';
import '../../l10n/tr.dart';

class PayExtras {
  const PayExtras({this.recurringDay, this.fromLabel, this.editArgs});
  /// Monthly on this day (1..28). Null = not recurring.
  final int? recurringDay;
  final String? fromLabel;
  /// Where "Edit" on the result screen goes back to.
  final Object? editArgs;
  bool get recurring => recurringDay != null;
}

abstract final class PayFlow {
  static final Map<String, PayExtras> _extras = {};
  static int _n = 0;
  /// OTP attempts used per draft so a closed-and-reopened sheet cannot reset the counter.
  static final Map<String, int> _otpWrong = {};
  static const maxOtpAttempts = 3;

  static String newDraftId(BankingRepository r) => 'drf-${r.today.iso}-${++_n}';

  static void setExtras(String draftId, PayExtras e) => _extras[draftId] = e;
  static PayExtras extras(String draftId) => _extras[draftId] ?? const PayExtras();

  static int attemptsLeft(String draftId) => maxOtpAttempts - (_otpWrong[draftId] ?? 0);
  static void wrongCode(String draftId) => _otpWrong[draftId] = (_otpWrong[draftId] ?? 0) + 1;

  /// Same details, new idempotency key: used after a clean failure ("nothing moved, safe to try again").
  static TransferDraft redraft(BankingRepository r, TransferDraft d) {
    final n = TransferDraft(
      id: newDraftId(r), kind: d.kind, fromAccountId: d.fromAccountId, amountMinor: d.amountMinor, toAccountId: d.toAccountId, payeeId: d.payeeId, newPayee: d.newPayee,
      billAccountId: d.billAccountId, merchant: d.merchant, preferredRail: d.preferredRail, purpose: d.purpose, note: d.note, scheduleOn: d.scheduleOn,
    );
    _extras[n.id] = extras(d.id);
    return n;
  }

  /// Authorises [draft]. Idempotent per draft id (the repository returns the stored outcome on a repeat).
  /// For a recurring draft the repository's one-off schedule is swapped for a monthly instruction.
  static Future<TransferOutcome> authorise(BankingRepository repo, TransferDraft draft, String otp) async {
    final ex = extras(draft.id);
    final before = repo.scheduled.map((s) => s.id).toSet();
    final o = await repo.authorise(draft, otp: otp);
    if (ex.recurring && o.status == OutcomeStatus.success && draft.scheduleOn != null) {
      final fresh = repo.scheduled.where((s) => !before.contains(s.id)).toList();
      for (final s in fresh) {
        await repo.cancelScheduled(s.id);
      }
      final toType = draft.kind == TransferKind.own ? 'account' : 'payee';
      await repo.createScheduled(
        name: tl('Monthly to {0}', [o.quote.recipientName]), kind: 'transfer', fromAccountId: draft.fromAccountId, toType: toType, toId: draft.toAccountId ?? draft.payeeId ?? '',
        amountMinor: draft.amountMinor, dayOfMonth: ex.recurringDay!,
      );
    }
    return o;
  }
}
