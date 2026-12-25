// STATEMENTS AND CERTIFICATES: monthly statements, and requests for a statement, a profit certificate or a balance letter.
// Documents are generated in the browser from mock data; the request and its status are persisted through the repository.
import { useMemo, useState } from 'react';
import { useNavigate, useParams } from 'react-router';
import { CheckCircle2, FileText, Loader2 } from 'lucide-react';
import { paths } from '../../app/routes';
import { useSession } from '../../app/session';
import { isRepoError } from '../../data/errors';
import { useMeta, useMutation, useQuery } from '../../data/query';
import { addDays, addMonths, formatMonthLong, formatDate, parseYmd, toYmd, daysInMonth } from '../../domain/dates';
import { buildBalanceLetter, buildProfitCertificate, buildStatement } from '../../domain/documents';
import type { DocumentFormat, DocumentKind, DocumentRequest } from '../../domain/servicing';
import { Button, EmptyState, ErrorState, Field, Input, LoadingRegion, Money, PageHeader, SectionHeader, Segmented, Select, SkeletonRows, Table, TabPanel, Tabs, Workspace, type Column } from '../../design';
import { useI18n } from '../../i18n';
import { DocumentSheet, type SheetData } from './DocumentSheet';
import { useDualDate } from './common';
import s from './accounts.module.css';

type Tab = 'statements' | 'request' | 'requests';
type Preset = 'lastMonth' | 'last3' | 'ytd' | 'custom';

function presetPeriod(p: Preset, today: string): { from: string; to: string } {
  const { y, m } = parseYmd(today);
  if (p === 'lastMonth') { const first = addMonths(toYmd(y, m, 1), -1); const q = parseYmd(first); return { from: first, to: toYmd(q.y, q.m, daysInMonth(q.y, q.m)) }; }
  if (p === 'last3') return { from: addMonths(toYmd(y, m, 1), -3), to: addDays(toYmd(y, m, 1), -1) };
  return { from: toYmd(y, 1, 1), to: today };
}

export default function StatementsPage() {
  const { accountId } = useParams();
  const navigate = useNavigate();
  const { t, lang } = useI18n();
  const { session } = useSession();
  const meta = useMeta();
  const dual = useDualDate(lang);
  const today = meta.data?.today ?? '2026-12-24';
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const accId = accountId ?? accounts.data?.[0]?.id ?? 'acc-sav';
  const account = accounts.data?.find((a) => a.id === accId);
  const docs = useQuery(['statementDocs', accId], (r) => r.listStatements(accId));
  const reqs = useQuery(['docRequests'], (r) => r.listDocumentRequests());
  const txns = useQuery(['txns', 'account', accId, 'all'], (r) => r.queryTransactions({ accountId: accId, limit: 500 }));
  const profits = useQuery(['profitStatements'], (r) => r.listProfitStatements());
  const [tab, setTab] = useState<Tab>('statements');

  // request form
  const [kind, setKind] = useState<DocumentKind>('statement');
  const [preset, setPreset] = useState<Preset>('lastMonth');
  const [custom, setCustom] = useState({ from: '', to: '' });
  const [asOf, setAsOf] = useState('');
  const [format, setFormat] = useState<DocumentFormat>('pdf');
  const [purpose, setPurpose] = useState('');
  const [touched, setTouched] = useState(false);
  const submit = useMutation((r, input: Parameters<typeof r.requestDocument>[0]) => r.requestDocument(input));
  const range = preset === 'custom' ? custom : presetPeriod(preset, today);
  const asOfDate = asOf || today;
  const periodError = kind === 'balance_letter' ? null
    : !range.from || !range.to ? t('ac.pickPeriod')
    : range.from > range.to ? t('ac.rangeError')
    : range.to > today ? t('ac.futureError') : null;
  const asOfError = kind === 'balance_letter' && asOfDate > today ? t('ac.futureAsOf') : null;
  const serverError = submit.error && isRepoError(submit.error) ? submit.error : null;
  const canProfit = !!account?.profitSharing;

  const [open, setOpen] = useState<{ sheet: SheetData; reference: string; format: DocumentFormat; issuedAt: string } | null>(null);
  const offset = meta.data?.hijriOffsetDays ?? 0;
  const nowLocal = meta.data?.nowLocal ?? '2026-12-24T09:30:00+05:30';

  const buildFor = (r: Pick<DocumentRequest, 'kind' | 'periodStart' | 'periodEnd' | 'asOf'>): SheetData | null => {
    if (!account || !txns.data) return null;
    if (r.kind === 'statement') return { kind: 'statement', data: buildStatement(account, txns.data.items, r.periodStart!, r.periodEnd!) };
    if (r.kind === 'profit_certificate') return { kind: 'profit_certificate', data: buildProfitCertificate(account, profits.data ?? [], r.periodStart!, r.periodEnd!) };
    return { kind: 'balance_letter', data: buildBalanceLetter(account, txns.data.items, r.asOf!, today) };
  };
  const openRequest = (r: DocumentRequest) => { const sheet = buildFor(r); if (sheet) { setOpen({ sheet, reference: r.reference, format: r.format, issuedAt: r.readyAt ?? r.requestedAt }); window.scrollTo?.({ top: 0 }); } };
  const openMonth = (m: { month: string; periodStart: string; periodEnd: string }) => {
    const sheet = buildFor({ kind: 'statement', periodStart: m.periodStart, periodEnd: m.periodEnd, asOf: null });
    if (sheet) setOpen({ sheet, reference: `STM-${accId.slice(-3).toUpperCase()}-${m.month}`, format: 'pdf', issuedAt: nowLocal });
  };

  const send = async () => {
    setTouched(true);
    if (periodError || asOfError || !account) return;
    const made = await submit.mutate({
      kind, accountId: accId, format: kind === 'statement' ? format : format === 'csv' ? 'pdf' : format, purpose, idempotencyKey: `${kind}-${accId}-${range.from}-${range.to}-${asOfDate}-${format}-${purpose}`,
      ...(kind === 'balance_letter' ? { asOf: asOfDate } : { periodStart: range.from, periodEnd: range.to }),
    });
    if (made) { setTab('requests'); setTouched(false); }
  };

  const statusCell = (r: DocumentRequest) => r.status === 'ready'
    ? <span className={s.ok}><CheckCircle2 size={14} aria-hidden /> {t('ac.ready')}</span>
    : <span className={s.working}><Loader2 size={14} aria-hidden className={s.spin} /> {t('ac.processing')}</span>;
  const reqCols: Column<DocumentRequest>[] = [
    { id: 't', header: t('ac.document'), label: '', primary: true, cell: (r) => <div className={s.desc}><span className={s.descTitle}>{r.title}</span><span className={s.descSub}>{r.periodStart ? `${formatDate(r.periodStart, lang)} to ${formatDate(r.periodEnd!, lang)}` : `${t('ac.asOf')} ${formatDate(r.asOf!, lang)}`} · {r.format.toUpperCase()} · <span className="mono">{r.reference}</span></span></div> },
    { id: 's', header: t('ac.status'), label: t('ac.status'), cell: statusCell },
    { id: 'o', header: <span className="sr-only">{t('ac.open')}</span>, label: '', align: 'end', cell: (r) => <Button size="sm" disabled={r.status !== 'ready'} onClick={() => openRequest(r)} aria-label={`${t('ac.open')}: ${r.title}`}>{t('ac.open')}</Button> },
  ];
  const stmtCols: Column<NonNullable<typeof docs.data>[number]>[] = [
    { id: 'm', header: t('ac.month'), label: '', primary: true, cell: (r) => <b>{formatMonthLong(r.month)}</b> },
    { id: 'o', header: t('ac.opening'), label: t('ac.opening'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.openingMinor} size="small" /> },
    { id: 'c', header: t('ac.closingBalance'), label: t('ac.closingBalance'), align: 'end', cell: (r) => <Money minor={r.closingMinor} size="small" /> },
    { id: 'n', header: t('ac.entries'), label: t('ac.entries'), align: 'end', hideBelow: 'sm', cell: (r) => r.count },
    { id: 'a', header: <span className="sr-only">{t('ac.open')}</span>, label: '', align: 'end', cell: (r) => <Button size="sm" icon={<FileText size={14} aria-hidden />} disabled={!txns.data} onClick={() => openMonth(r)} aria-label={`${t('ac.openStatement')}: ${formatMonthLong(r.month)}`}>{t('ac.openStatement')}</Button> },
  ];
  const myReqs = useMemo(() => (reqs.data ?? []).filter((r) => r.accountId === accId), [reqs.data, accId]);

  return (
    <div>
      <PageHeader title={t('ac.statementsTitle')} lead={t('ac.statementsLead')} breadcrumb={[{ label: t('nav.accounts'), to: paths.accounts.list() }, { label: account?.name ?? '…', to: paths.accounts.detail(accId) }, { label: t('ac.statementsTitle') }]} />
      {open && (
        <div className={s.openDoc}>
          <div className={`${s.openHead} no-print`}><SectionHeader title={t('ac.preview')} action={<Button variant="quiet" size="sm" onClick={() => setOpen(null)}>{t('common.close')}</Button>} /></div>
          <DocumentSheet sheet={open.sheet} request={{ reference: open.reference, format: open.format }} offset={offset} holder={session?.fullName ?? 'the account holder'} lang={lang} issuedAt={open.issuedAt} />
        </div>
      )}
      <Workspace
        narrowContext="stack" detailLabel={t('ac.statementsTitle')} contextLabel={t('ac.aboutDocs')} contextTitle={t('ac.aboutDocs')} contextButtonLabel={t('ac.aboutDocs')}
        detail={(
          <div className={s.stack}>
            <Field label={t('ac.account')} className={s.acctField}>
              <Select value={accId} onChange={(e) => { setOpen(null); navigate(paths.accounts.statements(e.target.value)); }}>{(accounts.data ?? []).map((a) => <option key={a.id} value={a.id}>{a.name}</option>)}</Select>
            </Field>
            <Tabs idPrefix="st" label={t('ac.statementsTitle')} value={tab} onChange={(v) => setTab(v as Tab)} items={[{ id: 'statements', label: t('ac.tabStatements') }, { id: 'request', label: t('ac.tabRequest') }, { id: 'requests', label: t('ac.tabRequests'), count: myReqs.length }]} />

            <TabPanel id="statements" value={tab} idPrefix="st">
              {docs.isLoading ? <LoadingRegion label={t('common.loading')}><SkeletonRows rows={6} cols={4} /></LoadingRegion>
                : docs.error ? <ErrorState error={docs.error} onRetry={() => void docs.refetch()} />
                : !docs.data?.length ? <EmptyState title={t('ac.noStatements')} compact>{t('ac.noStatementsBody')}</EmptyState>
                : <Table caption={t('ac.tabStatements')} columns={stmtCols} rows={docs.data} getRowId={(r) => r.id} />}
            </TabPanel>

            <TabPanel id="request" value={tab} idPrefix="st">
              <form className={s.form} onSubmit={(e) => { e.preventDefault(); void send(); }} noValidate>
                <div className={s.formRow}>
                  <span className={s.segLabel}>{t('ac.docType')}</span>
                  <Segmented<DocumentKind> label={t('ac.docType')} value={kind} onChange={(k) => { setKind(k); if (k !== 'statement' && format === 'csv') setFormat('pdf'); submit.reset(); }} options={[
                    { value: 'statement', label: t('ac.kindStatement') }, ...(canProfit ? [{ value: 'profit_certificate' as const, label: t('ac.kindCertificate') }] : []), { value: 'balance_letter', label: t('ac.kindLetter') },
                  ]} />
                </div>
                {kind === 'balance_letter' ? (
                  <Field label={t('ac.asOf')} hint={t('ac.asOfHint')} error={touched ? asOfError : undefined}><Input type="date" value={asOfDate} max={today} onChange={(e) => setAsOf(e.target.value)} /></Field>
                ) : (
                  <>
                    <Field label={t('ac.period')} hint={preset !== 'custom' ? `${dual(range.from)} → ${dual(range.to)}` : undefined} error={touched && preset !== 'custom' ? periodError : undefined}>
                      <Select value={preset} onChange={(e) => setPreset(e.target.value as Preset)}>
                        <option value="lastMonth">{t('ac.lastMonth')}</option><option value="last3">{t('ac.last3')}</option><option value="ytd">{t('ac.ytd')}</option><option value="custom">{t('ac.custom')}</option>
                      </Select>
                    </Field>
                    {preset === 'custom' && (
                      <div className={s.toolRow}>
                        <Field label={t('ac.from')} error={touched ? periodError : undefined}><Input type="date" value={custom.from} max={today} onChange={(e) => setCustom({ ...custom, from: e.target.value })} /></Field>
                        <Field label={t('ac.to')}><Input type="date" value={custom.to} max={today} onChange={(e) => setCustom({ ...custom, to: e.target.value })} /></Field>
                      </div>
                    )}
                  </>
                )}
                <div className={s.formRow}>
                  <span className={s.segLabel}>{t('ac.format')}</span>
                  <Segmented<DocumentFormat> label={t('ac.format')} value={format} onChange={setFormat} options={[
                    { value: 'pdf', label: t('ac.fmtPdf') }, ...(kind === 'statement' ? [{ value: 'csv' as const, label: 'CSV' }] : []), { value: 'text', label: t('ac.fmtText') },
                  ]} />
                </div>
                <Field label={t('ac.purpose')} optionalText={t('ac.optional')} hint={t('ac.purposeHint')}><Input value={purpose} maxLength={80} onChange={(e) => setPurpose(e.target.value)} placeholder={t('ac.purposePlaceholder')} /></Field>
                {serverError && <p role="alert" className={s.bad}>{serverError.message}</p>}
                <div className={s.formActions}><Button type="submit" variant="primary" loading={submit.isPending}>{t('ac.requestBtn')}</Button></div>
              </form>
            </TabPanel>

            <TabPanel id="requests" value={tab} idPrefix="st">
              {reqs.isLoading ? <LoadingRegion label={t('common.loading')}><SkeletonRows rows={3} cols={3} /></LoadingRegion>
                : reqs.error ? <ErrorState error={reqs.error} onRetry={() => void reqs.refetch()} />
                : !myReqs.length ? <EmptyState title={t('ac.noRequests')} compact action={<Button onClick={() => setTab('request')}>{t('ac.tabRequest')}</Button>}>{t('ac.noRequestsBody')}</EmptyState>
                : <><p className={s.fine} role="status">{myReqs.some((r) => r.status === 'processing') ? t('ac.preparing') : t('ac.allReady')}</p><Table caption={t('ac.tabRequests')} columns={reqCols} rows={myReqs} getRowId={(r) => r.id} /></>}
            </TabPanel>
          </div>
        )}
        context={(
          <div className={s.ctx}>
            <p className={s.ctxName}>{t('ac.aboutDocs')}</p>
            <dl className={`${s.ctxFacts} ${s.ctxStack}`}>
              <dt>{t('ac.kindStatement')}</dt><dd>{t('ac.aboutStatement')}</dd>
              <dt>{t('ac.kindCertificate')}</dt><dd>{t('ac.aboutCertificate')}</dd>
              <dt>{t('ac.kindLetter')}</dt><dd>{t('ac.aboutLetter')}</dd>
            </dl>
            <p className={s.ctxNote}>{t('ac.aboutNote')}</p>
            <p className={s.fine}>{t('common.disclaimer')}</p>
          </div>
        )}
      />
    </div>
  );
}
