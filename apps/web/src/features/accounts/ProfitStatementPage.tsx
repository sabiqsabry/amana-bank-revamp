// PROFIT STATEMENT: monthly and annual. Opening balance, average balance, the ratio applied, the announced profit credited,
// and a "how this was worked out" view that reproduces the arithmetic. Printable; Hijri beside Gregorian; announced, not guaranteed.
import { useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { Check, Copy, Printer } from 'lucide-react';
import { paths } from '../../app/routes';
import { useQuery } from '../../data/query';
import { formatMonthLong } from '../../domain/dates';
import { formatBps, formatMoney } from '../../domain/money';
import { ANNOUNCED_NOT_GUARANTEED } from '../../domain/documents';
import { annualProfit, profitYears } from '../../domain/profit';
import type { ProfitStatement } from '../../domain/models';
import { Button, ContractChip, EmptyState, ErrorState, Field, LoadingRegion, Money, PageHeader, SectionHeader, Select, ShareBar, Skeleton, SkeletonRows, Table, Tabs, TabPanel, useToast, type Column } from '../../design';
import { useI18n } from '../../i18n';
import { copyText, useDualDate } from './common';
import { ProfitWorking } from './ProfitWorking';
import './print.css';
import s from './accounts.module.css';

type View = 'monthly' | 'annual';

export default function ProfitStatementPage() {
  const { statementId } = useParams();
  const { t, lang } = useI18n();
  const navigate = useNavigate();
  const toast = useToast();
  const dual = useDualDate(lang);
  const q = useQuery(['profitStatements'], (r) => r.listProfitStatements());
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const [view, setView] = useState<View>('monthly');
  const [yearSel, setYearSel] = useState<string | null>(null);
  const [copied, setCopied] = useState(false);
  const list = q.data ? [...q.data].sort((a, b) => b.month.localeCompare(a.month)) : undefined;
  const st = list?.find((x) => x.id === statementId) ?? list?.[0];
  const acct = accounts.data?.find((a) => a.id === st?.accountId);
  const years = list ? profitYears(list) : [];
  const year = yearSel ?? years[0] ?? '';
  const annual = list && year ? annualProfit(list, year) : null;

  const copy = async () => { const ok = await copyText(ANNOUNCED_NOT_GUARANTEED); if (ok) { setCopied(true); setTimeout(() => setCopied(false), 2000); } else toast.push({ title: t('ac.copyFailed'), tone: 'error' }); };

  const annualCols: Column<ProfitStatement>[] = [
    { id: 'm', header: t('ac.month'), label: '', primary: true, cell: (r) => <Link to={paths.accounts.profitStatement(r.id)} onClick={() => setView('monthly')}>{formatMonthLong(r.month)}</Link> },
    { id: 'a', header: t('ac.avgBalance'), label: t('ac.avgBalance'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.avgDailyBalanceMinor} size="small" /> },
    { id: 'p', header: t('ac.poolRate'), label: t('ac.poolRate'), align: 'end', hideBelow: 'sm', cell: (r) => formatBps(r.poolGrossRateBps) },
    { id: 'r', header: t('ac.ratio'), label: t('ac.ratio'), align: 'end', cell: (r) => `${r.customerRatioPct} : ${r.bankRatioPct}` },
    { id: 'c', header: t('ac.credited'), label: t('ac.credited'), align: 'end', cell: (r) => <Money minor={r.profitMinor} size="small" tone="credit" sign="always" /> },
  ];

  return (
    <div className={s.narrowPage}>
      <PageHeader
        title={t('ac.profitStatement')} lead={t('ac.profitLead')} shariah
        breadcrumb={[{ label: t('nav.accounts'), to: paths.accounts.list() }, { label: acct?.name ?? t('ac.profitStatement'), to: acct ? paths.accounts.detail(acct.id) : undefined }, { label: t('ac.profitStatement') }]}
        actions={st && <Button variant="primary" icon={<Printer size={16} aria-hidden />} onClick={() => window.print()}>{t('ac.print')}</Button>}
      />
      {q.isLoading ? <LoadingRegion label={t('common.loading')}><Skeleton h="2.5rem" w="18rem" /><SkeletonRows rows={5} cols={3} /></LoadingRegion>
        : q.error ? <ErrorState error={q.error} onRetry={() => void q.refetch()} />
        : !st || !list ? <EmptyState title={t('ac.noProfitTitle')}>{t('ac.noProfitBody')}</EmptyState>
        : (
          <>
            <div className={s.profitControls + ' no-print'}>
              <Tabs idPrefix="ps" label={t('ac.profitView')} value={view} onChange={(v) => setView(v as View)} items={[{ id: 'monthly', label: t('ac.monthly') }, { id: 'annual', label: t('ac.annual') }]} />
              {view === 'monthly'
                ? <Field label={t('ac.month')} className={s.monthField}><Select value={st.id} onChange={(e) => navigate(paths.accounts.profitStatement(e.target.value), { replace: true })}>{list.map((x) => <option key={x.id} value={x.id}>{formatMonthLong(x.month)}</option>)}</Select></Field>
                : <Field label={t('ac.year')} className={s.monthField}><Select value={year} onChange={(e) => setYearSel(e.target.value)}>{years.map((y) => <option key={y} value={y}>{y}</option>)}</Select></Field>}
            </div>

            <TabPanel id="monthly" value={view} idPrefix="ps">
              <article className={s.statement} data-print-area aria-labelledby="ps-month-h">
                <header className={s.stHead} data-print-keep>
                  <p className={s.eyebrow}>{acct?.name ?? st.accountId} {acct && <>· {acct.contractIds.map((c) => <ContractChip key={c} id={c} size="sm" />)}</>}</p>
                  <h2 id="ps-month-h" className={s.stTitle}>{formatMonthLong(st.month)}</h2>
                  <p className={s.stPeriod}>{dual(st.periodStart)} <span aria-hidden>→</span><span className="sr-only"> {t('ac.to')} </span> {dual(st.periodEnd)}</p>
                </header>
                <div className={s.stGrid}>
                  <div className={s.stCell}><span className={s.figLabel}>{t('ac.opening')}</span><Money minor={st.openingBalanceMinor} size="lead" /><span className={s.figNote}>{t('ac.openingNote', { date: dual(st.periodStart) })}</span></div>
                  <div className={s.stCell}><span className={s.figLabel}>{t('ac.avgBalance')}</span><Money minor={st.avgDailyBalanceMinor} size="lead" /><span className={s.figNote}>{t('ac.avgNote', { days: st.days })}</span></div>
                  <div className={s.stCell}>
                    <span className={s.figLabel}>{t('ac.ratioApplied')}</span>
                    <ShareBar customerBps={st.customerRatioPct * 100} labels={{ customer: t('ac.you'), bank: 'Amãna' }} size="md" description={`${formatMonthLong(st.month)} profit-sharing ratio`} />
                    <span className={s.figNote}>{t('ac.ratioNote2', { pool: formatBps(st.poolGrossRateBps), eff: formatBps(st.effectiveCustomerRateBps) })}</span>
                  </div>
                  <div className={s.stCell + ' ' + s.stProfit}>
                    <span className={s.figLabel}>{t('ac.profitCredited')}</span>
                    <Money minor={st.profitMinor} size="lead" tone="credit" sign="always" word />
                    <span className={s.figNote}>{t('ac.creditedOn', { date: dual(st.creditedOn) })} · {t('ac.announcedOn', { date: dual(st.announcedOn) })}</span>
                  </div>
                </div>
                <p className={s.honest}>{ANNOUNCED_NOT_GUARANTEED} <span className={s.noprintInline}><Button size="sm" variant="quiet" icon={copied ? <Check size={14} aria-hidden /> : <Copy size={14} aria-hidden />} onClick={() => void copy()}>{copied ? t('ac.copied') : t('ac.copyHonest')}</Button></span></p>
                <ProfitWorking key={st.id} statementId={st.id} lang={lang} />
                <p className={s.fine}>{t('common.disclaimer')} {t('ac.demoRates')} <Link to={paths.accounts.history(st.accountId, { search: 'profit' })} className="no-print">{t('ac.seeCreditRow')}</Link></p>
              </article>
            </TabPanel>

            <TabPanel id="annual" value={view} idPrefix="ps">
              <article className={s.statement} data-print-area aria-labelledby="ps-year-h">
                {!annual ? <EmptyState title={t('ac.noProfitTitle')} compact>{t('ac.noProfitBody')}</EmptyState> : (
                  <>
                    <header className={s.stHead} data-print-keep>
                      <p className={s.eyebrow}>{acct?.name ?? st.accountId}</p>
                      <h2 id="ps-year-h" className={s.stTitle}>{t('ac.annualTitle', { year: annual.year })}</h2>
                      <p className={s.stPeriod}>{t('ac.annualRange', { from: formatMonthLong(annual.firstMonth), to: formatMonthLong(annual.lastMonth), n: annual.months })}</p>
                    </header>
                    <div className={s.stGrid}>
                      <div className={s.stCell + ' ' + s.stProfit}><span className={s.figLabel}>{t('ac.totalCredited')}</span><Money minor={annual.profitMinor} size="lead" tone="credit" sign="always" word /><span className={s.figNote}>{t('ac.totalNote', { n: annual.months })}</span></div>
                      <div className={s.stCell}><span className={s.figLabel}>{t('ac.avgBalance')}</span><Money minor={annual.avgDailyMinor} size="lead" /><span className={s.figNote}>{t('ac.avgAnnualNote', { days: annual.days })}</span></div>
                    </div>
                    <SectionHeader title={t('ac.byMonth')} level={3} />
                    <Table caption={t('ac.byMonth')} columns={annualCols} rows={annual.rows} getRowId={(r) => r.id} density="compact" />
                    <p className={s.sum}>{t('ac.totalRow')} <b>{formatMoney(annual.profitMinor)}</b></p>
                    <p className={s.honest}>{ANNOUNCED_NOT_GUARANTEED} {t('ac.notYet')}</p>
                    <p className={s.fine}>{t('common.disclaimer')} {t('ac.demoRates')}</p>
                  </>
                )}
              </article>
            </TabPanel>
          </>
        )}
    </div>
  );
}
