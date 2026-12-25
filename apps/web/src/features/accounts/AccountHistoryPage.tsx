// HISTORY: full-text search, filters (date presets, in/out, category, status, rail), sortable columns, sticky header,
// keyboard row navigation, paging for 170+ rows, a receipt drawer, and CSV export of exactly what is filtered.
import { useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { ChevronLeft, ChevronRight, Download, Search, X, SlidersHorizontal } from 'lucide-react';
import { paths } from '../../app/routes';
import { useMeta, useQuery } from '../../data/query';
import { DEFAULT_FILTERS, filterTransactions, paginate, sortTransactions, summarise, toCsv, type LedgerFilters, type SortKey, type SortState } from '../../domain/ledger';
import type { Transaction, TxnCategory, TxnStatus } from '../../domain/models';
import { Button, Drawer, EmptyState, ErrorState, Field, Input, LoadingRegion, Money, PageHeader, Segmented, Select, SkeletonRows } from '../../design';
import { useI18n } from '../../i18n';
import { CATEGORY_LABEL, RAIL_LABEL, downloadText } from './common';
import { ReceiptView } from './ReceiptView';
import { TxnTable } from './TxnTable';
import s from './accounts.module.css';

const PAGE = 25;
const DEFAULT_DIR: Record<SortKey, 'asc' | 'desc'> = { date: 'desc', amount: 'desc', description: 'asc', status: 'asc' };

export default function AccountHistoryPage() {
  const { id = '' } = useParams();
  const { t, lang } = useI18n();
  const navigate = useNavigate();
  const [params, setParams] = useSearchParams();
  const meta = useMeta();
  const today = meta.data?.today ?? '2026-12-24';
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const account = accounts.data?.find((a) => a.id === id);
  const all = useQuery(['txns', 'account', id, 'all'], (r) => r.queryTransactions({ accountId: id, limit: 500, sort: 'newest' }));

  const [f, setF] = useState<LedgerFilters>(() => ({ ...DEFAULT_FILTERS, search: params.get('search') ?? '' }));
  const [sort, setSort] = useState<SortState>({ key: 'date', dir: 'desc' });
  const [page, setPage] = useState(1);
  const [moreFilters, setMoreFilters] = useState(false);
  const patch = (p: Partial<LedgerFilters>) => { setF((x) => ({ ...x, ...p })); setPage(1); };
  const searchRef = useRef<HTMLInputElement>(null);

  // "/" jumps to search unless you are already typing somewhere.
  useEffect(() => {
    const k = (e: KeyboardEvent) => {
      const el = e.target as HTMLElement | null;
      if (e.key !== '/' || e.metaKey || e.ctrlKey || e.altKey || (el && /^(INPUT|TEXTAREA|SELECT)$/.test(el.tagName)) || el?.isContentEditable) return;
      e.preventDefault(); searchRef.current?.focus();
    };
    window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k);
  }, []);

  const rows = all.data?.items;
  const filtered = useMemo(() => (rows ? sortTransactions(filterTransactions(rows, f, today), sort) : []), [rows, f, today, sort]);
  const paged = paginate(filtered, page, PAGE);
  const sum = useMemo(() => summarise(filtered), [filtered]);
  const categories = useMemo(() => [...new Set((rows ?? []).map((x) => x.category))].sort() as TxnCategory[], [rows]);
  const rails = useMemo(() => [...new Set((rows ?? []).map((x) => x.rail))].sort(), [rows]);
  const active = f.search !== '' || f.preset !== 'all' || f.direction !== 'all' || f.category !== 'all' || f.status !== 'all' || f.rail !== 'all';
  const anyNotPosted = paged.items.some((x) => x.status !== 'completed');

  const onSort = (k: SortKey) => { setSort((cur) => (cur.key === k ? { key: k, dir: cur.dir === 'asc' ? 'desc' : 'asc' } : { key: k, dir: DEFAULT_DIR[k] })); setPage(1); };
  const txnId = params.get('txn');
  const receipt = useQuery(['receipt', txnId], (r) => r.getReceipt(txnId!), { enabled: !!txnId });
  const openTxn = (x: Transaction) => { const p = new URLSearchParams(params); p.set('txn', x.id); setParams(p); };
  const closeTxn = () => { const p = new URLSearchParams(params); p.delete('txn'); setParams(p, { replace: true }); };

  const exportCsv = () => downloadText(`amana-${id}-${today}${active ? '-filtered' : ''}.csv`, toCsv(filtered), 'text/csv');
  const crumbs = [{ label: t('nav.accounts'), to: paths.accounts.list() }, { label: account?.name ?? '…', to: paths.accounts.detail(id) }, { label: t('ac.history') }];

  return (
    <div>
      <PageHeader
        title={t('ac.historyTitle')} breadcrumb={crumbs} lead={t('ac.historyLead')}
        actions={<Button icon={<Download size={16} aria-hidden />} onClick={exportCsv} disabled={!filtered.length}>{t('ac.exportCsv')}</Button>}
      />
      <section className={s.toolbar} aria-label={t('ac.filters')}>
        <div className={s.toolRow}>
          <Field label={t('ac.searchLabel')} className={s.searchField}>
            <Input
              ref={searchRef} type="search" inputMode="search" value={f.search} onChange={(e) => patch({ search: e.target.value })} placeholder={t('ac.searchPlaceholder')} autoComplete="off" enterKeyHint="search"
              leading={<Search size={16} aria-hidden />} trailing={f.search ? <button type="button" className={s.clear} aria-label={t('ac.clearSearch')} onClick={() => { patch({ search: '' }); searchRef.current?.focus(); }}><X size={16} aria-hidden /></button> : <kbd className={s.kbd} aria-hidden>/</kbd>}
            />
          </Field>
          <Field label={t('ac.account')} className={s.acctField}>
            <Select value={id} onChange={(e) => navigate(paths.accounts.history(e.target.value))}>
              {(accounts.data ?? [{ id, name: id }]).map((a) => <option key={a.id} value={a.id}>{a.name}</option>)}
            </Select>
          </Field>
        </div>
        <button type="button" className={s.moreToggle} aria-expanded={moreFilters} aria-controls="more-filters" onClick={() => setMoreFilters((v) => !v)}>
          <SlidersHorizontal size={16} aria-hidden />{t('ac.filters')}
        </button>
        <div id="more-filters" className={moreFilters ? s.moreOpen : s.more}>
        <div className={s.toolRow}>
          <div className={s.seg}><span className={s.segLabel} id="seg-date">{t('ac.when')}</span>
            <Segmented size="sm" label={t('ac.when')} value={f.preset} onChange={(v) => patch({ preset: v })} options={[
              { value: 'all', label: t('ac.all') }, { value: '7d', label: t('ac.d7') }, { value: '30d', label: t('ac.d30') }, { value: '90d', label: t('ac.d90') }, { value: 'custom', label: t('ac.custom') },
            ]} /></div>
          <div className={s.seg}><span className={s.segLabel}>{t('ac.direction')}</span>
            <Segmented size="sm" label={t('ac.direction')} value={f.direction} onChange={(v) => patch({ direction: v })} options={[{ value: 'all', label: t('ac.all') }, { value: 'in', label: t('ac.in') }, { value: 'out', label: t('ac.out') }]} /></div>
        </div>
        {f.preset === 'custom' && (
          <div className={s.toolRow}>
            <Field label={t('ac.from')} error={f.from && f.to && f.from > f.to ? t('ac.rangeError') : undefined}><Input type="date" value={f.from} max={today} onChange={(e) => patch({ from: e.target.value })} /></Field>
            <Field label={t('ac.to')}><Input type="date" value={f.to} max={today} onChange={(e) => patch({ to: e.target.value })} /></Field>
          </div>
        )}
        <div className={s.toolRow}>
          <Field label={t('ac.category')}><Select value={f.category} onChange={(e) => patch({ category: e.target.value as TxnCategory | 'all' })}><option value="all">{t('ac.allCategories')}</option>{categories.map((c) => <option key={c} value={c}>{CATEGORY_LABEL[c]}</option>)}</Select></Field>
          <Field label={t('ac.status')}><Select value={f.status} onChange={(e) => patch({ status: e.target.value as TxnStatus | 'all' })}><option value="all">{t('ac.allStatuses')}</option><option value="completed">{t('common.completed')}</option><option value="pending">{t('common.pending')}</option><option value="held">{t('common.held')}</option><option value="failed">{t('common.failed')}</option></Select></Field>
          <Field label={t('ac.rail')}><Select value={f.rail} onChange={(e) => patch({ rail: e.target.value as LedgerFilters['rail'] })}><option value="all">{t('ac.allRails')}</option>{rails.map((r) => <option key={r} value={r}>{RAIL_LABEL[r] ?? r}</option>)}</Select></Field>
          <div className={s.resetCell}><Button variant="quiet" size="sm" onClick={() => { setF(DEFAULT_FILTERS); setPage(1); }} disabled={!active}>{t('ac.reset')}</Button></div>
        </div>
        </div>
      </section>

      <div className={s.summaryBar} role="status" aria-live="polite">
        {all.data && <>
          <span>{t('ac.showing', { from: paged.from, to: paged.to, total: filtered.length })}</span>
          <span className={s.sumItem}>{t('ac.moneyIn')} <Money minor={sum.inMinor} size="small" tone="credit" sign="always" /></span>
          <span className={s.sumItem}>{t('ac.moneyOut')} <Money minor={-sum.outMinor} size="small" sign="always" /></span>
          {sum.notPosted > 0 && <span className={s.sumItem}>{t('ac.notPostedCount', { n: sum.notPosted })}</span>}
        </>}
      </div>

      {anyNotPosted && (
        <details className={s.legend}>
          <summary>{t('ac.legend')}</summary>
          <dl>
            <dt>{t('common.pending')}</dt><dd>{t('ac.legendPending')}</dd>
            <dt>{t('common.held')}</dt><dd>{t('ac.legendHeld')}</dd>
            <dt>{t('common.failed')}</dt><dd>{t('ac.legendFailed')}</dd>
          </dl>
        </details>
      )}

      {all.isLoading ? <LoadingRegion label={t('common.loading')}><SkeletonRows rows={10} cols={4} /></LoadingRegion>
        : all.error ? <ErrorState error={all.error} onRetry={() => void all.refetch()} />
        : (
          <>
            <div className={s.tableCard}>
            <TxnTable
              rows={paged.items} lang={lang} caption={t('ac.historyTitle')} onActivate={openTxn} selectedId={txnId} sticky sort={sort} onSort={onSort} density="comfortable"
              empty={!filtered.length ? (
                <EmptyState title={active ? t('ac.noMatchTitle') : t('ac.emptyTitle')} compact action={active ? <Button variant="secondary" onClick={() => { setF(DEFAULT_FILTERS); setPage(1); }}>{t('ac.reset')}</Button> : undefined}>
                  {active ? t('ac.noMatchBody') : t('ac.emptyBody')}
                </EmptyState>
              ) : undefined}
            />
            </div>
            {paged.pages > 1 && (
              <nav className={s.pager} aria-label={t('ac.pages')}>
                <Button size="sm" icon={<ChevronLeft size={16} aria-hidden />} disabled={paged.page <= 1} onClick={() => setPage(paged.page - 1)}>{t('ac.prev')}</Button>
                <span aria-live="polite">{t('ac.pageOf', { page: paged.page, pages: paged.pages })}</span>
                <Button size="sm" iconAfter={<ChevronRight size={16} aria-hidden />} disabled={paged.page >= paged.pages} onClick={() => setPage(paged.page + 1)}>{t('ac.next')}</Button>
              </nav>
            )}
          </>
        )}
      <p className={s.fine}>{t('ac.keyboardHint')}</p>

      <Drawer open={!!txnId} onClose={closeTxn} title={t('ac.receipt')} hideTitle>
        {receipt.isLoading ? <LoadingRegion label={t('common.loading')}><SkeletonRows rows={6} cols={2} /></LoadingRegion>
          : receipt.error ? <ErrorState error={receipt.error} onRetry={() => void receipt.refetch()} compact />
          : receipt.data ? <ReceiptView receipt={receipt.data} lang={lang} variant="drawer" /> : null}
      </Drawer>
    </div>
  );
}
