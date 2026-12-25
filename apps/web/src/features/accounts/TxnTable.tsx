import { ArrowDown, ArrowUp, ArrowUpDown, Clock3, Lock, XCircle } from 'lucide-react';
import { formatDayMonth, formatTime } from '../../domain/dates';
import { statusNote, type SortKey, type SortState } from '../../domain/ledger';
import type { Lang, Transaction } from '../../domain/models';
import { Money, Table, cx, type Column } from '../../design';
import { useT } from '../../i18n';
import { RAIL_LABEL } from './common';
import s from './accounts.module.css';

function SortHead({ label, k, sort, onSort }: { label: string; k: SortKey; sort: SortState; onSort: (k: SortKey) => void }) {
  const on = sort.key === k;
  const Icon = !on ? ArrowUpDown : sort.dir === 'asc' ? ArrowUp : ArrowDown;
  const state = !on ? 'not sorted' : sort.dir === 'asc' ? 'ascending' : 'descending';
  return (
    <button type="button" className={cx(s.sortBtn, on && s.sortOn)} onClick={() => onSort(k)} aria-label={`Sort by ${label} (${state})`}>
      {label}<Icon size={14} aria-hidden />
    </button>
  );
}

export interface TxnTableProps {
  rows: Transaction[]; lang: Lang; caption: string; onActivate: (t: Transaction) => void; selectedId?: string | null; sticky?: boolean;
  sort?: SortState; onSort?: (k: SortKey) => void; empty?: React.ReactNode; density?: 'comfortable' | 'compact'; accountNames?: Record<string, string>;
}
/** The ledger table: sign AND word on every amount, and a plain sentence under any row that has not simply posted. */
export function TxnTable({ rows, lang, caption, onActivate, selectedId, sticky, sort, onSort, empty, density = 'compact', accountNames }: TxnTableProps) {
  const t = useT();
  const head = (label: string, k: SortKey) => (sort && onSort ? <SortHead label={label} k={k} sort={sort} onSort={onSort} /> : label);
  const cols: Column<Transaction>[] = [
    { id: 'date', header: head(t('ac.col.date'), 'date'), label: t('ac.col.date'), cell: (x) => <span className={s.dateCell}>{formatDayMonth(x.valueDate, lang)}<span className={s.dateSub}>{formatTime(x.postedAt)}</span></span> },
    {
      id: 'desc', header: head(t('ac.col.description'), 'description'), label: '', primary: true, cell: (x) => {
        const n = statusNote(x);
        return (
          <div className={s.desc}>
            <span className={s.descTitle}>{x.description}</span>
            {n && (
              <span className={cx(s.statusLine, s[`st-${x.status}`])}>
                {x.status === 'failed' ? <XCircle size={13} aria-hidden /> : x.status === 'held' ? <Lock size={13} aria-hidden /> : <Clock3 size={13} aria-hidden />}
                <b>{t(x.status === 'failed' ? 'common.failed' : x.status === 'held' ? 'common.held' : 'common.pending')}</b>
                <span>{x.status === 'failed' ? (x.meta.failureReason ?? n.body) : n.body.split('. ')[0] + '.'}</span>
              </span>
            )}
            <span className={s.descSub}>{RAIL_LABEL[x.rail] ?? x.rail}{accountNames?.[x.accountId] ? ` · ${accountNames[x.accountId]}` : ''}</span>
          </div>
        );
      },
    },
    {
      id: 'amt', header: head(t('ac.col.amount'), 'amount'), label: t('ac.col.amount'), align: 'end', cell: (x) => (
        <Money minor={x.amount} sign="always" word tone={x.status === 'failed' ? 'muted' : 'default'} className={x.status === 'failed' ? s.amtMuted : undefined} />
      ),
    },
    { id: 'bal', header: t('ac.col.balanceAfter'), label: t('ac.col.balanceAfter'), align: 'end', hideBelow: 'md', cell: (x) => (x.balanceAfter == null ? <span className={s.dateSub}>{t('ac.notPosted')}</span> : <Money minor={x.balanceAfter} size="small" tone="muted" />) },
  ];
  return <Table caption={caption} columns={cols} rows={rows} getRowId={(x) => x.id} onRowActivate={onActivate} selectedId={selectedId} sticky={sticky} empty={empty} density={density} />;
}
