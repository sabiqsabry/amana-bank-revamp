// Zakat: a helper, never a ruling and never an automatic deduction. Every number can be overridden; the working is always visible.
import '../accounts/print.css';
import { useMemo, useRef, useState } from 'react';
import { Printer, RotateCcw } from 'lucide-react';
import { formatDate } from '../../domain/dates';
import { calculateZakat, allocateEvenly, nisabFromWeight } from '../../domain/zakat';
import { formatMoney } from '../../domain/money';
import { metalValueMinor, zakatWorking } from '../../domain/planMath';
import type { Account, Charity, ZakatItemSetting, ZakatSettings } from '../../domain/models';
import { useLang, useT, type StringKey } from '../../i18n';
import { useMutation } from '../../data/query';
import { AmountInput, Button, Dialog, EmptyState, ErrorState, Field, Money, PageHeader, Rosette, Segmented, Select, Switch, Table, cx, type Column } from '../../design';
import { Async, Demo, Fine, MoneyFlow, Skel, T, useQuery, useWorld, type FlowResult } from './kit';
import s from './plan.module.css';
import z from './zakat.module.css';

type Group = 'cash' | 'metal' | 'receivable' | 'stock' | 'other' | 'liability';
interface Line { id: string; group: Group; kind: 'asset' | 'liability'; label: string; labelKey?: StringKey; hint?: string; consent: boolean; suggested: number; grams?: number; metal?: 'gold' | 'silver'; manual: boolean }
const GROUPS: { id: Group; title: StringKey; note: StringKey }[] = [
  { id: 'cash', title: 'pl.zk.g.cash', note: 'pl.zk.g.cashNote' }, { id: 'metal', title: 'pl.zk.g.metal', note: 'pl.zk.g.metalNote' }, { id: 'receivable', title: 'pl.zk.g.recv', note: 'pl.zk.g.recvNote' },
  { id: 'stock', title: 'pl.zk.g.stock', note: 'pl.zk.g.stockNote' }, { id: 'other', title: 'pl.zk.g.other', note: 'pl.zk.g.otherNote' }, { id: 'liability', title: 'pl.zk.g.debt', note: 'pl.zk.g.debtNote' },
];

function buildLines(items: ZakatItemSetting[]): Line[] {
  const out: Line[] = [];
  for (const i of items) {
    const group: Group = i.kind === 'liability' ? 'liability' : i.id === 'zs-gold' ? 'metal' : 'cash';
    out.push({ id: i.id, group, kind: i.kind, label: i.label, hint: i.note, consent: i.readWithConsent, suggested: i.valueMinor, grams: i.milligrams ? i.milligrams / 1000 : undefined, metal: i.id === 'zs-gold' ? 'gold' : undefined, manual: false });
  }
  out.push({ id: 'm-silver', group: 'metal', kind: 'asset', labelKey: 'pl.zk.m.silver', label: 'Silver you own', consent: false, suggested: 0, grams: 0, metal: 'silver', manual: true });
  out.push({ id: 'm-cash', group: 'cash', kind: 'asset', labelKey: 'pl.zk.m.cash', label: 'Cash in hand and accounts at other banks', consent: false, suggested: 0, manual: true });
  out.push({ id: 'm-recv', group: 'receivable', kind: 'asset', labelKey: 'pl.zk.m.recv', label: 'Money owed to you', consent: false, suggested: 0, manual: true });
  out.push({ id: 'm-stock', group: 'stock', kind: 'asset', labelKey: 'pl.zk.m.stock', label: 'Business stock for sale', consent: false, suggested: 0, manual: true });
  out.push({ id: 'm-other', group: 'other', kind: 'asset', labelKey: 'pl.zk.m.other', label: 'Other zakatable wealth', consent: false, suggested: 0, manual: true });
  out.push({ id: 'm-debt', group: 'liability', kind: 'liability', labelKey: 'pl.zk.m.debt', label: 'Other debts due now', consent: false, suggested: 0, manual: true });
  return out;
}

export default function ZakatPage() {
  const t = useT();
  const settings = useQuery(['zakat-settings'], (r) => r.getZakatSettings());
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const charities = useQuery(['charities'], (r) => r.listCharities());
  return (
    <div>
      <PageHeader
        title={t('pl.room.zakat')}
        lead={t('pl.zk.lead')}
        meta={<>{t('pl.zk.meta')}</>} shariah
      />
      <Async q={settings} rows={4}>{(st) => (
        accounts.data && charities.data ? <Calculator key={st.nisab.priceDate} settings={st} accounts={accounts.data} charities={charities.data} /> : accounts.error || charities.error ? <ErrorState error={accounts.error ?? charities.error} onRetry={() => { void accounts.refetch(); void charities.refetch(); }} /> : <Skel rows={4} />
      )}</Async>
    </div>
  );
}

function Calculator({ settings, accounts, charities }: { settings: ZakatSettings; accounts: Account[]; charities: Charity[] }) {
  const lang = useLang();
  const t = useT();
  const lbl = (l: Line) => (l.labelKey ? t(l.labelKey) : l.label);
  const d = (ymd: string) => formatDate(ymd, lang);
  const lines = useMemo(() => buildLines(settings.items), [settings.items]);
  const [consent, setConsent] = useState(false);
  const [basis, setBasis] = useState<'gold' | 'silver'>(settings.basis);
  const [over, setOver] = useState<Record<string, number | null>>({});
  const [grams, setGrams] = useState<Record<string, number>>(() => Object.fromEntries(lines.filter((l) => l.metal).map((l) => [l.id, l.grams ?? 0])));
  const [inc, setInc] = useState<Record<string, boolean>>({});
  const [price, setPrice] = useState<{ gold: number | null; silver: number | null }>({ gold: null, silver: null });
  const [payOver, setPayOver] = useState<number | null>(null);
  const [showWorking, setShowWorking] = useState(false);
  const [payOpen, setPayOpen] = useState(false);

  const ppg = { gold: price.gold ?? settings.nisab.gold.pricePerGramMinor, silver: price.silver ?? settings.nisab.silver.pricePerGramMinor };
  const nisabOf = (b: 'gold' | 'silver') => nisabFromWeight(settings.nisab[b].milligrams, ppg[b]);
  const valueOf = (l: Line): number => {
    const o = over[l.id];
    if (o != null) return o;
    if (l.metal) return metalValueMinor(grams[l.id] ?? 0, ppg[l.metal]);
    return l.consent && !consent ? 0 : l.suggested;
  };
  const included = (l: Line) => inc[l.id] ?? true;
  const calcInput = lines.map((l) => ({ kind: l.kind, valueMinor: valueOf(l), included: included(l) }));
  const nisab = nisabOf(basis);
  const calc = calculateZakat(calcInput, nisab);
  const due = calc.dueMinor;
  const give = payOver ?? due;

  const basisName = t(basis === 'gold' ? 'pl.basis.gold' : 'pl.basis.silver');
  const nisabGrams = settings.nisab[basis].milligrams / 1000;
  const working = zakatWorking(calc, {
    assets: lines.filter((l) => l.kind === 'asset' && included(l) && valueOf(l) > 0).map((l) => ({ label: l.metal ? t('pl.zk.w.grams', { label: lbl(l), g: grams[l.id] ?? 0 }) : lbl(l), valueMinor: valueOf(l) })),
    liabilities: lines.filter((l) => l.kind === 'liability' && included(l) && valueOf(l) > 0).map((l) => ({ label: lbl(l), valueMinor: valueOf(l) })),
    basis, nisabGrams, pricePerGramMinor: ppg[basis], priceDate: d(settings.nisab.priceDate),
  }).map((l) => {
    // The maths module returns English sentences for its own lines; the page words them in the chosen language from the same figures.
    if (l.id === 'assets') return { ...l, label: t('pl.zk.w.assets') };
    if (l.id === 'net') return { ...l, label: t('pl.zk.w.net') };
    if (l.id === 'nisab') return { ...l, label: t('pl.zk.w.nisab', { basis: basisName, g: nisabGrams, price: formatMoney(ppg[basis], { currency: false }), date: d(settings.nisab.priceDate) }) };
    if (l.id === 'rate') return calc.aboveNisab ? { ...l, label: t('pl.zk.w.rateOn', { pct: 2.5 }), text: t('pl.zk.w.calc', { net: calc.netMinor }) } : { ...l, label: t('pl.zk.w.rateOff'), text: t('pl.zk.w.short') };
    if (l.id === 'due') return { ...l, label: t('pl.zk.due') };
    return l;
  });

  return (
    <div className={s.split2}>
      <div className={cx(s.stack, z.sheet)}>
        {/* 1 and 2: what you hold and owe */}
        <section aria-labelledby="hold-h" className={s.block}>
          <h2 id="hold-h" className={z.step}><span className={z.stepNo} aria-hidden>1</span>{t('pl.zk.s1')}</h2>
          <Switch checked={consent} onChange={setConsent} label={t('pl.zk.consent')} hint={t('pl.zk.consentHint')} />
          {GROUPS.map((g) => {
            const rows = lines.filter((l) => l.group === g.id);
            const sub = rows.filter((l) => included(l)).reduce((a, l) => a + valueOf(l), 0);
            return (
              <div key={g.id} className={z.group} role="group" aria-labelledby={`g-${g.id}`}>
                {g.id === 'liability' && <h2 id="owe-h" className={z.step}><span className={z.stepNo} aria-hidden>2</span>{t('pl.zk.s2')}</h2>}
                <div className={z.groupHead}><h3 id={`g-${g.id}`} className={z.groupTitle}>{g.id === 'liability' ? t('pl.zk.deductions') : t(g.title)}</h3><span className={z.groupSub}><Money minor={sub} size="body" /></span></div>
                <p className={s.note}>{t(g.note)}</p>
                <ul className={z.lines}>
                  {rows.map((l) => {
                    const val = valueOf(l);
                    const edited = over[l.id] != null && over[l.id] !== (l.metal ? metalValueMinor(grams[l.id] ?? 0, ppg[l.metal]) : l.suggested);
                    const unread = l.consent && !consent && over[l.id] == null;
                    return (
                      <li key={l.id} className={cx(z.line, !included(l) && z.off)}>
                        <label className={z.check}><input type="checkbox" checked={included(l)} onChange={(e) => setInc((p) => ({ ...p, [l.id]: e.target.checked }))} /><span className="sr-only">{t('pl.zk.include')} </span><span className={z.lineLabel}>{lbl(l)}</span></label>
                        <div className={z.lineCtl}>
                          {l.metal && (
                            <Field label={t('pl.zk.grams')}>
                              <input className={z.gramsInput} type="number" inputMode="decimal" min={0} step="0.001" value={grams[l.id] ?? 0} aria-label={t('pl.zk.gramsOf', { label: lbl(l) })}
                                onChange={(e) => { setGrams((p) => ({ ...p, [l.id]: Math.max(0, Number(e.target.value) || 0) })); setOver((p) => ({ ...p, [l.id]: null })); }} />
                            </Field>
                          )}
                          <Field label={l.metal ? t('pl.zk.value') : t('pl.amount')}>
                            <AmountInput valueMinor={unread ? null : val} placeholder={unread ? t('pl.zk.notRead') : '0.00'} onChange={(m) => setOver((p) => ({ ...p, [l.id]: m ?? (l.consent ? 0 : null) }))} />
                          </Field>
                        </div>
                        <p className={z.lineNote}>
                          {!unread && l.hint && <span>{l.hint}</span>}
                          {l.metal && over[l.id] == null && <span>{t('pl.zk.perGram', { g: grams[l.id] ?? 0, price: formatMoney(ppg[l.metal]) })} <Demo>{t('pl.demo')}</Demo></span>}
                          {edited && <span className={z.edited}>{t('pl.zk.edited', { amt: formatMoney(l.metal ? metalValueMinor(grams[l.id] ?? 0, ppg[l.metal]) : l.suggested) })} <button type="button" className={s.linkBtn} onClick={() => setOver((p) => ({ ...p, [l.id]: null }))}><RotateCcw size={12} aria-hidden /> {t('pl.reset')}</button></span>}
                        </p>
                      </li>
                    );
                  })}
                </ul>
              </div>
            );
          })}
        </section>

        {/* 3: nisab */}
        <section aria-labelledby="nisab-h" className={s.block}>
          <h2 id="nisab-h" className={z.step}><span className={z.stepNo} aria-hidden>3</span>{t('pl.zk.s3')}</h2>
          <Segmented label={t('pl.zk.basis')} value={basis} onChange={(b) => setBasis(b)} options={[{ value: 'silver', label: t('pl.basis.silver') }, { value: 'gold', label: t('pl.basis.gold') }]} />
          <p className={s.lead}>{t(basis === 'gold' ? 'pl.zk.goldNote' : 'pl.zk.silverNote')} {t('pl.zk.scholars')}</p>
          <div className={s.tableWrap}>
            <NisabTable settings={settings} basis={basis} ppg={ppg} price={price} setPrice={setPrice} nisabOf={nisabOf} />
          </div>
          <Fine>{t('pl.zk.prices', { date: d(settings.nisab.priceDate) })} <Demo>{t('pl.demo')}</Demo> {settings.nisab.sourceNote}</Fine>
        </section>

        {/* 4: date */}
        <section aria-labelledby="date-h" className={s.block}>
          <h2 id="date-h" className={z.step}><span className={z.stepNo} aria-hidden>4</span>{t('pl.zk.s4')}</h2>
          <p className={s.lead}><span className={z.hijriMark} aria-hidden /><T k="pl.zk.dateLine" v={{ label: <b>{settings.zakatDate.label}</b>, next: <b>{settings.zakatDate.label} 1448</b>, date: d(settings.zakatDate.nextGregorianApprox), n: settings.zakatDate.daysAway }} /></p>
          <Fine>{settings.zakatDate.note} {t('pl.zk.dateShift')}</Fine>
        </section>

        {/* 5: pay */}
        <PaySection settings={settings} accounts={accounts} charities={charities} give={give} due={due} setGive={setPayOver} calcNet={calc.netMinor} basis={basis} open={payOpen} setOpen={setPayOpen} />

        <Summary settings={settings} charities={charities} calc={calc} basis={basis} nisab={nisab} due={due} />
      </div>

      <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.zk.due')} id="zakat-result">
        <div className={z.result}>
          <p className={z.resultKey}>{t('pl.zk.due')}</p>
          <div aria-live="polite" aria-atomic="true"><Money minor={due} size="balance" alwaysShow /></div>
          <p className={z.resultNote}>{calc.aboveNisab ? <T k="pl.zk.resAbove" v={{ net: <Money minor={calc.netMinor} size="body" alwaysShow /> }} /> : <T k="pl.zk.resBelow" v={{ short: <Money minor={calc.shortfallToNisabMinor} size="body" alwaysShow />, basis: basisName }} />}</p>
          <div className={z.meter} role="img" aria-label={t('pl.zk.meterAlt', { net: formatMoney(calc.netMinor), basis: basisName, nisab: formatMoney(nisab), pos: t(calc.aboveNisab ? 'pl.zk.atOrAbove' : 'pl.zk.below') })}>
            <span className={z.meterFill} style={{ width: `${Math.min(100, Math.round((calc.netMinor / Math.max(1, nisab)) * 100))}%` }} />
          </div>
          <dl className={s.facts}>
            <div className={s.fact}><dt>{t('pl.zk.assets')}</dt><dd><Money minor={calc.assetsMinor} size="body" alwaysShow /></dd></div>
            <div className={s.fact}><dt>{t('pl.zk.deductions')}</dt><dd><Money minor={-calc.liabilitiesMinor} size="body" alwaysShow /></dd></div>
            <div className={s.fact}><dt>{t('pl.zk.netShort')}</dt><dd><Money minor={calc.netMinor} size="body" alwaysShow /></dd></div>
            <div className={s.fact}><dt>{t('pl.hub.zakat.nisab', { basis: basisName })}</dt><dd><Money minor={nisab} size="body" alwaysShow /></dd></div>
          </dl>
          <div className={s.actions}>
            <Button variant="secondary" onClick={() => setShowWorking(true)}>{t('pl.zk.working')}</Button>
            <Button variant="primary" onClick={() => document.getElementById('pay-h')?.scrollIntoView({ block: 'start' })} disabled={due <= 0}>{t('pl.zk.choose')}</Button>
          </div>
          <Fine>{settings.disclaimer}</Fine>
        </div>
      </aside>

      <Dialog open={showWorking} onClose={() => setShowWorking(false)} title={t('pl.zk.working')} description={t('pl.zk.workingDesc')}>
        <table className={z.working}>
          <caption className="sr-only">{t('pl.zk.workingCap')}</caption>
          <tbody>
            {working.map((l) => (
              <tr key={l.id} className={cx(z[`w-${l.kind}`])}>
                <th scope="row">{l.label}{l.text && <span className={z.workText}>{l.text}</span>}</th>
                <td>{l.valueMinor != null && <Money minor={l.valueMinor} size="body" alwaysShow />}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </Dialog>
    </div>
  );
}

function NisabTable({ settings, basis, ppg, price, setPrice, nisabOf }: { settings: ZakatSettings; basis: 'gold' | 'silver'; ppg: { gold: number; silver: number }; price: { gold: number | null; silver: number | null }; setPrice: (p: { gold: number | null; silver: number | null }) => void; nisabOf: (b: 'gold' | 'silver') => number }) {
  const t = useT();
  type R = { id: 'gold' | 'silver' };
  const cols: Column<R>[] = [
    { id: 'b', header: t('pl.zk.tBasis'), primary: true, cell: (r) => <b>{t(r.id === 'gold' ? 'pl.basis.gold' : 'pl.basis.silver')}{r.id === basis && <span className={s.tag} style={{ marginInlineStart: 8 }}>{t('pl.zk.inUse')}</span>}</b> },
    { id: 'g', header: t('pl.zk.weight'), align: 'end', cell: (r) => `${settings.nisab[r.id].milligrams / 1000} g` },
    { id: 'p', header: t('pl.zk.ppg'), label: t('pl.zk.ppg'), align: 'end', cell: (r) => (
      <span className={z.priceCell}><AmountInput valueMinor={ppg[r.id]} onChange={(m) => setPrice({ ...price, [r.id]: m })} /></span>
    ) },
    { id: 'n', header: t('pl.zk.nisabLkr'), align: 'end', cell: (r) => <b><Money minor={nisabOf(r.id)} size="body" alwaysShow /></b> },
  ];
  return <Table<R> caption={t('pl.zk.nisabCap')} columns={cols} rows={[{ id: 'silver' }, { id: 'gold' }]} getRowId={(r) => r.id} />;
}

function PaySection({ settings, accounts, charities, give, due, setGive, calcNet, basis, open, setOpen }: { settings: ZakatSettings; accounts: Account[]; charities: Charity[]; give: number; due: number; setGive: (n: number | null) => void; calcNet: number; basis: 'gold' | 'silver'; open: boolean; setOpen: (b: boolean) => void }) {
  const t = useT();
  const payFrom = accounts.filter((a) => a.type !== 'term_investment');
  const [from, setFrom] = useState(payFrom[0]?.id ?? 'acc-sav');
  const [picked, setPicked] = useState<string[]>([]);
  const [amounts, setAmounts] = useState<Record<string, number>>({});
  const key = useRef(`zk-${Math.random().toString(36).slice(2)}`);
  const pay = useMutation((r, a: Parameters<typeof r.payZakat>[0]) => r.payZakat(a));
  const acc = payFrom.find((a) => a.id === from);
  const alloc = picked.map((id) => ({ charityId: id, amountMinor: amounts[id] ?? 0 }));
  const total = alloc.reduce((a, x) => a + x.amountMinor, 0);
  const spread = (ids: string[], amt = give) => setAmounts(Object.fromEntries(allocateEvenly(amt, ids).map((x) => [x.charityId, x.amountMinor])));
  const toggle = (id: string) => { const next = picked.includes(id) ? picked.filter((x) => x !== id) : [...picked, id]; setPicked(next); spread(next); };
  const diff = give - total;
  const problem = !picked.length ? t('pl.zk.p.pick') : give <= 0 ? t('pl.zk.p.enter') : diff !== 0 ? t('pl.zk.p.alloc', { total: formatMoney(total), give: formatMoney(give) }) : acc && total > acc.availableMinor ? t('pl.zk.p.avail', { name: acc.name, amt: formatMoney(acc.availableMinor) }) : null;
  const nameOf = (id: string) => charities.find((c) => c.id === id)?.name ?? id;

  const run = async (): Promise<FlowResult> => {
    const p = await pay.mutate({ fromAccountId: from, allocations: alloc, basis, netZakatableMinor: calcNet, idempotencyKey: key.current });
    if (!p) throw new Error(t('pl.zk.notPaid'));
    key.current = `zk-${Math.random().toString(36).slice(2)}`;
    return {
      tone: 'ok', title: t('pl.zk.paid'), message: p.aqad,
      settle: acc ? { label: t('pl.zk.balAfterOf', { name: acc.name }), from: acc.balanceMinor, to: acc.balanceMinor - p.totalMinor } : undefined,
      facts: [{ label: t('pl.receipt'), value: <span className="mono">{p.receiptNo}</span> }, { label: t('pl.zk.paidOn'), value: `${formatDate(p.paidOn)} · ${p.hijriLabel}` }, ...p.allocations.map((a) => ({ label: nameOf(a.charityId), value: <Money minor={a.amountMinor} size="body" alwaysShow /> })), { label: t('pl.total'), value: <Money minor={p.totalMinor} size="body" alwaysShow /> }],
      next: <Button variant="secondary" icon={<Printer size={16} aria-hidden />} onClick={() => printSummary()}>{t('pl.zk.printSummary')}</Button>,
    };
  };

  return (
    <section aria-labelledby="pay-h" className={s.block}>
      <h2 id="pay-h" className={z.step}><span className={z.stepNo} aria-hidden>5</span>{t('pl.zk.s5')}</h2>
      <p className={s.note}><T k="pl.zk.payNote" v={{ demo: <Demo>{t('pl.demo')}</Demo> }} /></p>
      <div className={s.formGrid}>
        <Field label={t('pl.zk.giveAmt')} hint={give !== due ? t('pl.zk.changed', { amt: formatMoney(due) }) : t('pl.zk.starts')}>
          <AmountInput valueMinor={give} onChange={(m) => { setGive(m); if (picked.length) spread(picked, m ?? 0); }} />
        </Field>
        <Field label={t('pl.payFrom')}>
          <Select value={from} onChange={(e) => setFrom(e.target.value)}>{payFrom.map((a) => <option key={a.id} value={a.id}>{t('pl.zk.availOpt', { name: a.name, amt: formatMoney(a.availableMinor, { decimals: false }) })}</option>)}</Select>
        </Field>
      </div>
      <fieldset className={z.recipients}>
        <legend className={z.legend}>{t('pl.zk.recipients')}</legend>
        {charities.map((c) => (
          <div key={c.id} className={cx(z.recipient, !c.zakatEligible && z.off)}>
            <label className={z.check}>
              <input type="checkbox" disabled={!c.zakatEligible} checked={picked.includes(c.id)} onChange={() => toggle(c.id)} />
              <span className={z.recName}><b>{c.name}</b><span className={s.note}>{c.cause}. {t(c.zakatEligible ? 'pl.zk.eligible' : 'pl.zk.notEligible')} {t('pl.zk.registration')} <Demo>{c.registration.label}</Demo></span></span>
            </label>
            {picked.includes(c.id) && <span className={z.recAmt}><span className="sr-only">{t('pl.zk.amtFor', { name: c.name })}</span><AmountInput valueMinor={amounts[c.id] ?? 0} onChange={(m) => setAmounts((p) => ({ ...p, [c.id]: m ?? 0 }))} /></span>}
          </div>
        ))}
      </fieldset>
      <div className={s.actions}>
        <Button variant="secondary" onClick={() => spread(picked)} disabled={!picked.length}>{t('pl.zk.split')}</Button>
        <Button variant="primary" onClick={() => setOpen(true)} disabled={!!problem}>{t('pl.zk.reviewPay')}</Button>
        {problem && <span className={s.note} role="status">{problem}</span>}
      </div>
      <MoneyFlow open={open} onClose={() => { setOpen(false); }} title={t('pl.zk.reviewTitle')} intro={t('pl.zk.reviewIntro')}
        rows={[
          { label: t('pl.zk.intention'), value: t('pl.zk.zakatAlMal') }, { label: t('pl.zk.tBasis'), value: t('pl.basisNisab', { basis: t(basis === 'gold' ? 'pl.basis.gold' : 'pl.basis.silver') }) },
          ...alloc.map((a) => ({ label: nameOf(a.charityId), value: <Money minor={a.amountMinor} size="body" alwaysShow /> })),
          { label: t('pl.total'), value: <b><Money minor={total} size="body" alwaysShow /></b> }, { label: t('pl.fee'), value: 'LKR 0.00' }, { label: t('pl.from'), value: acc?.name ?? '' },
          { label: t('pl.balanceAfter'), value: acc ? <Money minor={acc.balanceMinor - total} size="body" alwaysShow /> : '' }, { label: t('pl.arrives'), value: t('pl.zk.arrival') },
        ]}
        notices={[t('pl.zk.notice')]} authoriseLabel={t('pl.zk.authorise')} onAuthorise={run} />
      {pay.error != null && !open && <ErrorState error={pay.error} compact />}
      <Fine>{settings.lastPayment.aqad}</Fine>
    </section>
  );
}

function printSummary() { window.print(); }

function Summary({ settings, charities, calc, basis, nisab, due }: { settings: ZakatSettings; charities: Charity[]; calc: ReturnType<typeof calculateZakat>; basis: 'gold' | 'silver'; nisab: number; due: number }) {
  const w = useWorld();
  const t = useT();
  const lang = useLang();
  const lp = settings.lastPayment;
  const nameOf = (id: string) => charities.find((c) => c.id === id)?.name ?? id;
  const cols: Column<(typeof lp.recipients)[number]>[] = [
    { id: 'n', header: t('pl.zk.recipient'), primary: true, cell: (r) => nameOf(r.charityId) },
    { id: 'a', header: t('pl.amount'), align: 'end', cell: (r) => <Money minor={r.amountMinor} size="body" alwaysShow /> },
  ];
  return (
    <section aria-labelledby="sum-h" className={cx(s.block, 'zakat-summary')}>
      <div className={z.sumHead}>
        <h2 id="sum-h" className={z.step}>{t('pl.zk.annual')}</h2>
        <Button variant="secondary" icon={<Printer size={16} aria-hidden />} onClick={printSummary}>{t('pl.zk.printPdf')}</Button>
      </div>
      <div className={cx(z.paper, 'zakat-print')} data-print-area>
        <Rosette place="receipt" opacity={0.07} className={z.paperMark} />
        <header className={z.paperHead}><p className={z.paperKey}>{t('pl.zk.paperKey')}</p><h3 className={z.paperTitle}>{t('pl.zk.paperTitle')}</h3><p className={s.note}>{t('pl.zk.prepared', { when: w.ready ? `${formatDate(w.today, lang)} · ${w.hijri(w.today)}` : '' })} {t('pl.illustrative')}</p></header>
        <h4 className={z.paperSub}>{t('pl.zk.lastPayment')}</h4>
        <dl className={s.facts}>
          <div className={s.fact}><dt>{t('pl.zk.paidOn')}</dt><dd>{formatDate(lp.paidOn, lang)} · {lp.hijriLabel}</dd></div>
          <div className={s.fact}><dt>{t('pl.receipt')}</dt><dd className="mono">{lp.receiptNo}</dd></div>
          <div className={s.fact}><dt>{t('pl.zk.tBasis')}</dt><dd>{t('pl.basisNisab', { basis: t(lp.basis === 'gold' ? 'pl.basis.gold' : 'pl.basis.silver') })}</dd></div>
          <div className={s.fact}><dt>{t('pl.zk.netWealth')}</dt><dd><Money minor={lp.netZakatableMinor} size="body" alwaysShow /></dd></div>
          <div className={s.fact}><dt>{t('pl.zk.totalPaid')}</dt><dd><b><Money minor={lp.totalMinor} size="body" alwaysShow /></b></dd></div>
        </dl>
        <Table caption={t('pl.zk.recipCap')} columns={cols} rows={lp.recipients} getRowId={(r) => r.charityId} density="compact" />
        <h4 className={z.paperSub}>{t('pl.zk.thisYear')}</h4>
        <dl className={s.facts}>
          <div className={s.fact}><dt>{t('pl.zk.netWealth')}</dt><dd><Money minor={calc.netMinor} size="body" alwaysShow /></dd></div>
          <div className={s.fact}><dt>{t('pl.zk.nisabDemo', { basis: t(basis === 'gold' ? 'pl.basis.gold' : 'pl.basis.silver'), date: formatDate(settings.nisab.priceDate, lang) })}</dt><dd><Money minor={nisab} size="body" alwaysShow /></dd></div>
          <div className={s.fact}><dt>{t('pl.zk.due')}</dt><dd><b><Money minor={due} size="body" alwaysShow /></b></dd></div>
        </dl>
        <p className={s.fine}>{lp.aqad} {settings.disclaimer}</p>
      </div>
    </section>
  );
}
void EmptyState;
