// A generated document on a "printed" surface (the Rosette is permitted on statements): statement, profit certificate, balance confirmation.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/feedback.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/rosette.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/documents.dart';
import '../../domain/hijri.dart';
import '../../domain/money.dart';
import '../../domain/profit_working.dart';
import 'statement_text.dart';
import 'statements_screen.dart' show docTitle;
import 'txn_ui.dart';
import '../../l10n/tr.dart';

class DocumentPreviewScreen extends StatefulWidget {
  const DocumentPreviewScreen({super.key, required this.requestId});
  final String requestId;
  @override
  State<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends State<DocumentPreviewScreen> {
  StatementDoc? _doc;
  bool _loading = true, _failed = false;

  DocRequest? get _req => context.repo.docRequests.where((r) => r.id == widget.requestId).firstOrNull;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = _req;
    if (r == null) { setState(() => _loading = false); return; }
    if (r.kind != DocKind.statement) { setState(() { _loading = false; _failed = false; }); return; }
    setState(() { _loading = true; _failed = false; });
    try {
      final d = await context.repo.generateStatement(r.accountId, r.period);
      if (mounted) setState(() { _doc = d; _loading = false; });
    } on RepositoryException {
      if (mounted) setState(() { _loading = false; _failed = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final r = _req;
    if (r == null) return PageScaffold(title: tl('Document'), child: ErrorState(title: tl('Document not found'), body: tl('This request is no longer listed.'), onRetry: () => Navigator.of(context).maybePop()));
    final a = repo.account(r.accountId);
    final lang = context.lang;
    final t = context.t;
    final c = context.c;
    String? text;
    Widget? body;
    if (!_loading && !_failed) {
      switch (r.kind) {
        case DocKind.statement:
          final d = _doc!;
          text = statementText(d, a, lang: lang);
          body = _StatementBody(doc: d);
        case DocKind.profitCertificate:
          final all = repo.profitStatements(accountId: a.id);
          final sum = ProfitAnnual.of(all, int.parse(r.period));
          text = profitCertificateText(a, sum, requestedAt: r.requestedAt);
          body = _CertificateBody(summary: sum);
        case DocKind.balanceConfirmation:
          text = balanceConfirmationText(a, r);
          body = _BalanceBody(req: r);
      }
    }
    return PageScaffold(
      title: docTitle(r, lang),
      subtitle: '${a.name} \u00b7 ${a.maskedNumber}',
      slivers: gutter([
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Sp.sm),
            child: Container(
              decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rLg, border: Border.all(color: c.line)),
              child: ClipRRect(
                borderRadius: Rad.rLg,
                child: RosetteBackdrop(
                  place: RosettePlace.receipt, opacity: 0.06, tile: 40, fadeBottom: true,
                  child: Padding(
                    padding: const EdgeInsets.all(Sp.lg),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Am\u00e3na (concept)', style: t.h3),
                      Text(docTitle(r, lang).toUpperCase(), style: t.captionStrong.copyWith(letterSpacing: 0.8, color: c.muted)),
                      const SizedBox(height: Sp.xs),
                      Text(tl('Ref {0} · issued {1}', [r.reference, Dates.format(Ymd.parse(r.requestedAt), lang)]), style: t.mono),
                      const SizedBox(height: Sp.md),
                      if (_loading) const LedgerSkeleton(rows: 5) else if (_failed) ErrorState(compact: true, onRetry: _load) else body!,
                      const SizedBox(height: Sp.lg),
                      Text(docDisclaimer, style: t.disclosure),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (text != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.lg),
              child: Column(children: [
                AmanaButton(label: tl('Copy as text'), icon: LucideIcons.copy, onPressed: () => copyText(context, text!)),
                const SizedBox(height: Sp.sm),
                Text(tl('Export as PDF is not part of this concept; the document is copied as plain text.'), style: t.caption),
              ]),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: Sp.xl)),
      ]),
    );
  }
}

class _StatementBody extends StatelessWidget {
  const _StatementBody({required this.doc});
  final StatementDoc doc;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      KeyValue(tl('Opening balance'), Money.format(doc.openingMinor)),
      KeyValue(tl('Credits in'), Money.format(doc.creditsMinor, signed: true)),
      KeyValue(tl('Debits out'), Money.format(-doc.debitsMinor)),
      KeyValue(tl('Closing balance'), Money.format(doc.closingMinor), strong: true, divider: false),
      const SizedBox(height: Sp.lg),
      Text(tl('{0} posted transactions, oldest first', [doc.transactions.length]), style: t.labelMuted),
      const SizedBox(height: Sp.xs),
      for (final x in doc.transactions.reversed)
        Container(
          padding: const EdgeInsets.symmetric(vertical: Sp.sm),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
          child: Semantics(
            container: true, label: tl('{0}, {1} {2}, {3}, balance {4}', [x.description, x.directionWord, Money.spoken(x.amount.abs()), x.valueDate, Money.spoken(x.balanceAfter ?? 0)]),
            child: ExcludeSemantics(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 44, child: Text(Dates.short(Ymd.parse(x.valueDate)), style: t.caption)),
                Expanded(child: Text(x.description, style: t.label, maxLines: 2, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: Sp.sm),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  MoneyText(x.amount, size: 14, signed: true, color: x.amount > 0 ? c.profit : c.ink, showCode: false),
                  if (x.balanceAfter != null) Text(Money.format(x.balanceAfter!, code: false), style: t.caption),
                ]),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class _CertificateBody extends StatelessWidget {
  const _CertificateBody({required this.summary});
  final ProfitAnnual summary;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    if (summary.isEmpty) return Text(tl('No profit has been announced for {0} on this account.', [summary.year]), style: t.body);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tl('This confirms the announced profit credited to the account in {0}.', [summary.year]), style: t.body),
      const SizedBox(height: Sp.md),
      FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: MoneyText(summary.totalProfitMinor, size: 36, weight: FontWeight.w600, color: c.profit, signed: true, direction: 'credit')),
      Text(tl('over {0} months, {1} days · average daily balance {2}', [summary.months.length, summary.totalDays, Money.format(summary.averageDailyMinor)]), style: t.labelMuted),
      const SizedBox(height: Sp.md),
      for (final p in summary.months)
        KeyValue(Dates.monthYear(p.month), tl('{0}  ·  credited {1} (≈ {2})', [Money.format(p.profitMinor), Dates.short(Ymd.parse(p.creditedOn)), HijriDate.fromGregorian(Ymd.parse(p.creditedOn)).formatShort()])),
      const SizedBox(height: Sp.sm),
      Text(tl('Profit is announced, not guaranteed. Illustrative. Not a Shariah ruling.'), style: t.caption),
    ]);
  }
}

class _BalanceBody extends StatelessWidget {
  const _BalanceBody({required this.req});
  final DocRequest req;
  @override
  Widget build(BuildContext context) {
    final f = req.figures;
    final d = Ymd.parse(req.period);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tl('As at {0} (≈ {1}) the account held:', [Dates.format(d, context.lang), HijriDate.fromGregorian(d).format()]), style: context.t.body),
      const SizedBox(height: Sp.md),
      KeyValue(tl('Balance'), Money.format(f['balance'] ?? 0), strong: true),
      KeyValue(tl('On hold'), Money.format(f['holds'] ?? 0)),
      KeyValue(tl('Available'), Money.format(f['available'] ?? 0), strong: true, divider: false),
    ]);
  }
}
