// Pots: sub-ledgers of Amãna Savings. Plan against actual, in words as well as bars; the Ramadan countdown sits above them.
import { useState } from 'react';
import { Plus } from 'lucide-react';
import { Link, useNavigate } from 'react-router';
import { paths } from '../../app/routes';
import { formatDate } from '../../domain/dates';
import { currentMonthlyRate, planNow, planWording, projectFinish } from '../../domain/planMath';
import { formatMoney } from '../../domain/money';
import type { Pot } from '../../domain/models';
import { useLang, useT } from '../../i18n';
import { useMutation } from '../../data/query';
import { Button, ContractChip, EmptyState, Money, PageHeader, PlanBar, SectionHeader, useToast } from '../../design';
import { Async, T, plural, useQuery, useWorld } from './kit';
import { PotForm } from './PotForm';
import s from './plan.module.css';
import p from './pots.module.css';

export function PotStatus({ pot, today }: { pot: Pot; today: string }) {
  const lang = useLang();
  const t = useT();
  const np = planNow(pot, today);
  const rate = currentMonthlyRate(pot.ledger, today);
  const proj = projectFinish(pot.balanceMinor, pot.targetMinor, rate, today);
  const wording = np.planMinor != null ? planWording(np.actualMinor, np.planMinor, pot.monthlyPlanMinor) : null;
  return (
    <div className={p.status}>
      {wording && <span className={wording.state === 'behind' ? s.warn : s.good}>{wording.state === 'on' ? t('pl.pt.onPlan') : <T k={wording.state === 'ahead' ? 'pl.hub.pots.ahead' : 'pl.hub.pots.behind'} v={{ amt: <Money minor={Math.abs(wording.deltaMinor)} size="body" /> }} />}{wording.state !== 'on' && wording.months > 0 && <span className={s.muted} style={{ fontWeight: 400 }}> ({t('pl.pt.aboutMonths', { m: plural(t, wording.months, 'pl.nMonth', 'pl.nMonths') })})</span>}</span>}
      {proj.date && !proj.reached && <span className={s.muted}>{t('pl.pt.pace', { date: formatDate(proj.date, lang) })}</span>}
      {proj.reached && <span className={s.good}>{t('pl.pt.reached')}</span>}
    </div>
  );
}

export default function PotsPage() {
  const w = useWorld();
  const nav = useNavigate();
  const toast = useToast();
  const lang = useLang();
  const t = useT();
  const pots = useQuery(['pots'], (r) => r.listPots());
  const acc = useQuery(['account', 'acc-sav'], (r) => r.getAccount('acc-sav'));
  const create = useMutation((r, i: Parameters<typeof r.createPot>[0]) => r.createPot(i));
  const [open, setOpen] = useState(false);
  const eid = pots.data?.find((x) => x.id === 'pot-eid');
  return (
    <div>
      <PageHeader title={t('pl.room.pots')} lead={t('pl.pt.lead')}
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.pots') }]} shariah
        actions={<Button variant="primary" icon={<Plus size={18} aria-hidden />} onClick={() => setOpen(true)}>{t('pl.pt.new')}</Button>} />
      <section className={p.ramadan} aria-labelledby="ram-h">
        <div className={p.ramNo} aria-hidden><span>{w.meta?.daysToRamadan ?? 46}</span><small>{t('pl.pt.days')}</small></div>
        <div>
          <h2 id="ram-h" className={p.ramTitle}>{t('pl.pt.ramBegins', { n: w.meta?.daysToRamadan ?? 46 })}</h2>
          <p className={s.note}>{t('pl.pt.expected', { date: w.meta ? formatDate(w.meta.ramadanStart, lang) : '' })}{eid && w.ready ? <> <T k="pl.pt.eid" v={{ bal: <b>{formatMoney(eid.balanceMinor)}</b>, rest: <>{eid.targetMinor ? t('pl.pt.eidOf', { target: formatMoney(eid.targetMinor) }) : null}{eid.targetDate ? t('pl.pt.eidBy', { date: formatDate(eid.targetDate, lang) }) : null}</> }} /></> : null}</p>
        </div>
      </section>
      <div className={s.stack}>
        <section aria-labelledby="pl-h" className={s.block}>
          <SectionHeader title={t('pl.pt.yours')} id="pl-h" note={acc.data ? <T k="pl.pt.free" v={{ amt: <b>{formatMoney(acc.data.freeToSpendMinor)}</b> }} /> : undefined} />
          <Async q={pots} rows={3}>{(ps) => ps.length === 0 ? <EmptyState title={t('pl.pt.none')} action={<Button variant="primary" onClick={() => setOpen(true)}>{t('pl.pt.create')}</Button>}>{t('pl.pt.noneHint')}</EmptyState> : (
            <ul className={p.list}>
              {ps.map((pot) => {
                const np = planNow(pot, w.today);
                return (
                  <li key={pot.id} className={p.item}>
                    <div className={p.itemHead}>
                      <h3 className={p.name}><Link to={paths.plan.pot(pot.id)}>{pot.name}</Link></h3>
                      <span className={p.chips}>{pot.contractIds.map((c) => <ContractChip key={c} id={c} size="sm" />)}</span>
                      <Money minor={pot.balanceMinor} size="lead" className={p.bal} />
                    </div>
                    <PlanBar actualMinor={np.actualMinor} planMinor={np.planMinor} targetMinor={pot.targetMinor} label={np.planMinor != null ? t('pl.pt.barAlt', { name: pot.name, actual: formatMoney(np.actualMinor), plan: formatMoney(np.planMinor) }) : t('pl.pt.barAltNoPlan', { name: pot.name, actual: formatMoney(np.actualMinor) })} />
                    <div className={p.nums}>
                      {pot.targetMinor != null ? <span><T k="pl.pt.ofTarget" v={{ target: <b>{formatMoney(pot.targetMinor)}</b> }} />{pot.targetDate ? <> {t('pl.pt.byDate', { date: formatDate(pot.targetDate, lang) })}</> : null}</span> : <span>{t('pl.pt.noTarget')}</span>}
                      {np.planMinor != null && <span>{t('pl.pt.planToday', { amt: formatMoney(np.planMinor) })}</span>}
                    </div>
                    <PotStatus pot={pot} today={w.today} />
                  </li>
                );
              })}
            </ul>
          )}</Async>
          <p className={s.fine}>{t('pl.pt.projNote')}</p>
        </section>
      </div>
      <PotForm key={String(open)} open={open} onClose={() => setOpen(false)} title={t('pl.pt.new')} saveLabel={t('pl.pt.createSave')} onSave={async (i) => { const pot = await create.mutate(i); if (!pot) throw create.error ?? new Error(t('pl.pt.notCreated')); toast.push({ title: t('pl.pt.created', { name: pot.name }), tone: 'success' }); nav(paths.plan.pot(pot.id)); }} />
    </div>
  );
}
