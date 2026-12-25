/// The history filter as plain data, convertible to a [TxnQuery] (date presets are relative to the demo "today").
library;

import '../../data/banking_repository.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';

enum DatePreset { all, last7, thisMonth, lastMonth, last3Months }

class HistoryFilter {
  const HistoryFilter({this.preset = DatePreset.all, this.direction = DirectionFilter.all, this.categories = const {}, this.statuses = const {}, this.rails = const {}, this.accountId});
  final DatePreset preset;
  final DirectionFilter direction;
  final Set<String> categories, rails;
  final Set<TxnStatus> statuses;
  final String? accountId;

  bool get isDefault => preset == DatePreset.all && direction == DirectionFilter.all && categories.isEmpty && statuses.isEmpty && rails.isEmpty;
  /// How many separate filters are on (the account scope does not count).
  int get activeCount => (preset == DatePreset.all ? 0 : 1) + (direction == DirectionFilter.all ? 0 : 1) + (categories.isEmpty ? 0 : 1) + (statuses.isEmpty ? 0 : 1) + (rails.isEmpty ? 0 : 1);

  HistoryFilter copyWith({DatePreset? preset, DirectionFilter? direction, Set<String>? categories, Set<TxnStatus>? statuses, Set<String>? rails, String? accountId, bool clearAccount = false}) => HistoryFilter(
      preset: preset ?? this.preset, direction: direction ?? this.direction, categories: categories ?? this.categories, statuses: statuses ?? this.statuses, rails: rails ?? this.rails,
      accountId: clearAccount ? null : (accountId ?? this.accountId));

  /// Inclusive date range for the preset; null bounds mean open.
  (Ymd?, Ymd?) range(Ymd today) => switch (preset) {
        DatePreset.all => (null, null),
        DatePreset.last7 => (today.addDays(-6), today),
        DatePreset.thisMonth => (Ymd(today.y, today.m, 1), today),
        DatePreset.lastMonth => () {
            final first = Ymd(today.y, today.m, 1).addMonths(-1);
            return (first, Ymd(first.y, first.m, daysInMonth(first.y, first.m)));
          }(),
        DatePreset.last3Months => (Ymd(today.y, today.m, 1).addMonths(-2), today),
      };

  /// Rails are not part of [TxnQuery]; the screen applies [matchesRail] after the query.
  TxnQuery toQuery(Ymd today, String text) {
    final (from, to) = range(today);
    return TxnQuery(accountId: accountId, text: text, categories: categories, direction: direction, statuses: statuses, from: from, to: to, limit: 1000);
  }

  bool matchesRail(Transaction t) => rails.isEmpty || rails.contains(t.rail);
}

/// Groups newest-first transactions by value date, preserving order.
List<(String, List<Transaction>)> groupByDay(Iterable<Transaction> txns) {
  final out = <(String, List<Transaction>)>[];
  for (final t in txns) {
    if (out.isEmpty || out.last.$1 != t.valueDate) {
      out.add((t.valueDate, [t]));
    } else {
      out.last.$2.add(t);
    }
  }
  return out;
}
