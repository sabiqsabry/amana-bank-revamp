// "How this was worked out": the arithmetic of one profit statement, reproduced from the stored daily balances and checked against the stored numbers.
import { useState } from 'react';
import { Check, ChevronDown, X } from 'lucide-react';
import { useQuery } from '../../data/query';
import { formatDate } from '../../domain/dates';
import { formatBps, formatMoney } from '../../domain/money';
import { verifyProfit } from '../../domain/profit';
import type { Lang } from '../../domain/models';
import { ErrorState, LoadingRegion, Money, SkeletonRows, Table, cx, type Column } from '../../design';
import { useI18n } from '../../i18n';
import s from './accounts.module.css';

const big = (n: bigint) => n.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ',');
const CHECK_LABEL: Record<string, string> = {
  days: 'Days in the period', sum: 'Sum of daily closing balances', avg: 'Average daily balance', rate: 'Your effective rate (basis points)', profit: 'Announced profit', closing: 'Closing balance', ratio: 'Your share plus Amãna’s share (%)',
};
const isMoney = (id: string) => id === 'sum' || id === 'avg' || id === 'profit' || id === 'closing';

export function ProfitWorking({ statementId, lang }: { statementId: string; lang: Lang }) {
  const { t } = useI18n();
  const [open, setOpen] = useState(false);
  const [days, setDays] = useState(false);
  const q = useQuery(['profitWorking', statementId], (r) => r.getProfitWorking(statementId), { enabled: open });
  const w = q.data;
  const v = w ? verifyProfit(w) : null;
  const st = w?.statement;
  const dayCols: Column<{ date: string; closingMinor: number }>[] = [
    { id: 'd', header: t('ac.col.date'), label: t('ac.col.date'), primary: true, cell: (r) => formatDate(r.date, lang) },
    { id: 'b', header: t('ac.closing'), label: t('ac.closing'), align: 'end', cell: (r) => <Money minor={r.closingMinor} size="small" /> },
  ];
  const checkCols: Column<NonNullable<typeof v>['checks'][number]>[] = [
    { id: 'n', header: t('ac.check'), label: '', primary: true, cell: (c) => CHECK_LABEL[c.id] },
    { id: 's', header: t('ac.stored'), label: t('ac.stored'), align: 'end', cell: (c) => (isMoney(c.id) ? formatMoney(c.stored) : c.stored) },
    { id: 'c', header: t('ac.recomputed'), label: t('ac.recomputed'), align: 'end', cell: (c) => (isMoney(c.id) ? formatMoney(c.computed) : c.computed) },
    { id: 'o', header: t('ac.result'), label: t('ac.result'), align: 'end', cell: (c) => (c.ok ? <span className={s.ok}><Check size={14} aria-hidden /> {t('ac.matches')}</span> : <span className={s.bad}><X size={14} aria-hidden /> {t('ac.differs')}</span>) },
  ];
  return (
    <section className={s.work} aria-labelledby={`work-h-${statementId}`}>
      <h3 id={`work-h-${statementId}`} className={s.workH}>
        <button type="button" className={s.workBtn} aria-expanded={open} aria-controls={`work-${statementId}`} onClick={() => setOpen((o) => !o)}>
          <ChevronDown size={18} aria-hidden className={cx(s.chev, open && s.chevOpen)} />{t('ac.howWorked')}
        </button>
      </h3>
      <div id={`work-${statementId}`} data-work hidden={!open} className={s.workBody}>
        {q.isLoading && <LoadingRegion label={t('common.loading')}><SkeletonRows rows={4} cols={2} /></LoadingRegion>}
        {!!q.error && <ErrorState error={q.error} onRetry={() => void q.refetch()} compact />}
        {w && v && st && (
          <ol className={s.steps}>
            <li>
              <h4>{t('ac.step1')}</h4>
              <p>{t('ac.step1Body', { days: v.steps.days, from: formatDate(st.periodStart, lang), to: formatDate(st.periodEnd, lang) })}</p>
              <p className={s.sum}>{t('ac.sumOf')} <b>{formatMoney(v.steps.dailySumMinor)}</b></p>
              <button type="button" className={s.linkBtn} aria-expanded={days} onClick={() => setDays((d) => !d)}>{days ? t('ac.hideDays') : t('ac.showDays', { n: v.steps.days })}</button>
              {days && <div className={s.daysTable}><Table caption={t('ac.dailyBalances')} columns={dayCols} rows={w.daily.map((d) => ({ date: d.date, closingMinor: d.closingMinor }))} getRowId={(r) => r.date} density="compact" /></div>}
            </li>
            <li>
              <h4>{t('ac.step2')}</h4>
              <p className={s.eq}>{formatMoney(v.steps.dailySumMinor)} ÷ {v.steps.days} = <b>{formatMoney(v.steps.avgDailyMinor)}</b></p>
              <p className={s.fine}>{t('ac.roundNote')}</p>
            </li>
            <li>
              <h4>{t('ac.step3')}</h4>
              <p>{t('ac.step3Body', { pool: formatBps(st.poolGrossRateBps), you: st.customerRatioPct, bank: st.bankRatioPct, date: formatDate(st.announcedOn, lang) })}</p>
              <p className={s.eq}>{formatBps(st.poolGrossRateBps)} × {st.customerRatioPct}% = <b>{formatBps(v.steps.effectiveBps)}</b> {t('ac.aYear')}</p>
            </li>
            <li>
              <h4>{t('ac.step4')}</h4>
              <p className={s.eq}>{formatMoney(v.steps.avgDailyMinor)} × {formatBps(st.poolGrossRateBps)} × {st.customerRatioPct}% × {v.steps.days} ÷ 365 = <b>{formatMoney(v.steps.profitMinor)}</b></p>
              <p className={s.fine}>{t('ac.exactNote', { num: big(v.steps.numerator), den: big(v.steps.denominator) })}</p>
            </li>
            <li>
              <h4>{t('ac.step5')} <span className={v.ok ? s.ok : s.bad}>{v.ok ? t('ac.allMatch') : t('ac.someDiffer')}</span></h4>
              <Table caption={t('ac.step5')} columns={checkCols} rows={v.checks} getRowId={(c) => c.id} density="compact" />
            </li>
          </ol>
        )}
      </div>
    </section>
  );
}
