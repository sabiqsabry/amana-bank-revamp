// Statements and certificates: request a statement for a month, a profit certificate, a balance confirmation.
// Requests are kept by the repository (docRequests) so they survive leaving the screen.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/feedback.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/haptics.dart';
import '../../design/page_transitions.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/documents.dart';
import '../../domain/l10n.dart';
import '../../l10n/strings.dart';
import 'acc_strings.dart';
import 'document_preview_screen.dart';
import 'txn_ui.dart';
import '../../l10n/tr.dart';

class StatementsScreen extends StatefulWidget {
  const StatementsScreen({super.key, this.accountId});
  final String? accountId;
  @override
  State<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends State<StatementsScreen> {
  String? _accountId, _month;
  DocKind? _busy;

  Future<void> _request(DocKind kind, String accountId, String period) async {
    setState(() => _busy = kind);
    try {
      final r = await context.repo.requestDocument(kind: kind, accountId: accountId, period: period);
      Haptics.success();
      if (mounted) openDocument(context, r.id);
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final lang = context.lang;
    final accountId = _accountId ?? widget.accountId ?? 'acc-sav';
    final acc = repo.account(accountId);
    final months = repo.statementMonths(accountId);
    final month = months.contains(_month) ? _month! : (months.isEmpty ? null : months.first);
    final hasProfit = acc.profitSharing != null || acc.isTerm;
    final requests = repo.docRequests;
    final year = repo.today.y;
    return PageScaffold(
      title: context.tr(AStr.statementsShort),
      subtitle: tl('and certificates'),
      banner: repo.sim.offline ? AmanaBanner(kind: BannerKind.offline, text: context.tr(Str.offlineBanner)) : null,
      slivers: gutter([
        SliverToBoxAdapter(child: SectionHeader(tl('Account'), padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.xs))),
        SliverToBoxAdapter(
          child: Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
            for (final a in repo.accounts) ChoiceChipX(label: a.name, selected: a.id == accountId, onTap: () => setState(() { _accountId = a.id; _month = null; })),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(context.tr(AStr.requestStatement))),
        if (months.isEmpty)
          SliverToBoxAdapter(child: EmptyState(compact: true, title: tl('No activity to report'), body: tl('A statement needs at least one posted transaction in the month.')))
        else ...[
          SliverToBoxAdapter(
            child: Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
              for (final m in months) ChoiceChipX(label: Dates.monthYear(m, lang), selected: m == month, onTap: () => setState(() => _month = m)),
            ]),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: Sp.md),
              child: AmanaButton(
                label: month == null ? tl('Choose a month') : tl('Get {0} statement', [Dates.monthYear(month, lang)]), icon: LucideIcons.fileText, loading: _busy == DocKind.statement,
                onPressed: month == null || _busy != null ? null : () => _request(DocKind.statement, accountId, month),
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(child: SectionHeader(tl('Certificates'))),
        SliverToBoxAdapter(
          child: Group(children: [
            ListRow(
              title: tl('Profit certificate {0}', [year]), subtitle: hasProfit ? tl('Announced profit credited so far this year') : tl('Only for accounts that share profit'), leading: const Icon(LucideIcons.award, size: 22), minHeight: 64,
              trailing: _busy == DocKind.profitCertificate ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
              onTap: !hasProfit || _busy != null ? null : () => _request(DocKind.profitCertificate, accountId, '$year'), chevron: hasProfit,
              semanticLabel: tl('Profit certificate {0}. {1}', [year, hasProfit ? 'Announced profit credited so far this year. Request' : 'Not available for this account']),
            ),
            ListRow(
              title: tl('Balance confirmation'), subtitle: tl('Balance, holds and available as at {0}', [Dates.format(repo.today, lang)]), leading: const Icon(LucideIcons.badgeCheck, size: 22), minHeight: 64, divider: false,
              trailing: _busy == DocKind.balanceConfirmation ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
              onTap: _busy != null ? null : () => _request(DocKind.balanceConfirmation, accountId, repo.today.iso),
              semanticLabel: tl('Balance confirmation as at {0}. Request', [Dates.format(repo.today, lang)]),
            ),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(context.tr(AStr.myRequests))),
        if (requests.isEmpty)
          SliverToBoxAdapter(child: EmptyState(compact: true, icon: LucideIcons.folderOpen, title: tl('Nothing requested yet'), body: tl('Documents you request are kept here so you can open them again.')))
        else
          SliverToBoxAdapter(child: Group(children: [
            for (final r in requests) Builder(builder: (context) {
              final a = repo.account(r.accountId);
              final ready = r.status == DocStatus.ready;
              return ListRow(
                title: docTitle(r, lang), subtitle: tl('{0} · requested {1}', [a.name, Dates.format(Ymd.parse(r.requestedAt), lang)]),
                leading: const Icon(LucideIcons.fileCheck, size: 22),
                trailing: Text(ready ? context.tr(AStr.ready) : context.tr(AStr.processing), style: t.captionStrong.copyWith(color: ready ? context.c.profit : context.c.warning)),
                onTap: () => openDocument(context, r.id), minHeight: 64,
                semanticLabel: tl('{0}, {1}, {2}. Open', [docTitle(r, lang), a.name, ready ? 'ready' : 'being prepared']),
              );
            }),
          ])),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.only(top: Sp.lg, bottom: Sp.xl), child: Text(docDisclaimer, style: t.disclosure))),
      ]),
    );
  }
}

String docTitle(DocRequest r, Lang lang) => switch (r.kind) {
      DocKind.statement => tl('Statement {0}', [Dates.monthYear(r.period, lang)]),
      DocKind.profitCertificate => tl('Profit certificate {0}', [r.period]),
      DocKind.balanceConfirmation => tl('Balance confirmation {0}', [Dates.format(Ymd.parse(r.period), lang)]),
    };

Future<void> openDocument(BuildContext context, String requestId) =>
    Navigator.of(context, rootNavigator: true).push(amanaRoute<void>(DocumentPreviewScreen(requestId: requestId), settings: const RouteSettings(name: '/accounts/document')));
