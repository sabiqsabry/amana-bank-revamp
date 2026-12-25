import type { TermRatioRow } from '../../domain/models';
import { ShareBar, Table, type Column } from '../../design';
import { useT, type TFn } from '../../i18n';
import { Demo } from './kit';

/** "12 months" from the ratio table data, shown in the chosen language. */
export const tenorText = (t: TFn, tenor: string): string => { const m = /^(\d+) months?$/.exec(tenor); return m ? t(Number(m[1]) === 1 ? 'pl.nMonth' : 'pl.nMonths', { n: m[1]! }) : tenor; };

/** Customer:bank profit-sharing ratio by tenor. Demo values, shown with a Share Bar so the split is seen, not just read. */
export function RatioTable({ rows, highlight }: { rows: TermRatioRow[]; highlight?: string }) {
  const t = useT();
  const cols: Column<TermRatioRow>[] = [
    { id: 't', header: t('pl.rt.tenor'), primary: true, cell: (r) => <b>{tenorText(t, r.tenor)}</b> },
    { id: 'r', header: t('pl.rt.ratio'), align: 'end', cell: (r) => `${r.customer} : ${r.bank}` },
    { id: 'b', header: t('pl.rt.share'), label: t('pl.rt.share'), cell: (r) => <div style={{ minWidth: '9rem' }}><ShareBar customerBps={r.customer * 100} size="sm" legend="none" description={t('pl.rt.alt', { tenor: tenorText(t, r.tenor) })} animate={false} /></div> },
    { id: 's', header: t('pl.rt.source'), hideBelow: 'md', cell: () => <Demo>{t('pl.demo')}</Demo> },
  ];
  return <Table<TermRatioRow> caption={t('pl.rt.cap')} columns={cols} rows={rows} getRowId={(r) => r.tenor} selectedId={highlight} />;
}
