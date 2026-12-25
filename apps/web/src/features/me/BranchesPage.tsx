// Branches and ATMs: list + a schematic map drawn in SVG (no tiles, no network). Positions are demo values; only the head-office address is public.
import { useMemo, useState } from 'react';
import { Banknote, Building2, Landmark } from 'lucide-react';
import { EmptyState, Field, Input, PageHeader, Segmented, Switch } from '../../design';
import { useQuery } from '../../data/query';
import { weekdayOf } from '../../domain/dates';
import type { Branch } from '../../domain/models';
import { useI18n, type StringKey } from '../../i18n';
import { Async, Note } from './parts';
import { openNow } from './logic/hours';
import { makeProjector, spread } from './logic/map';
import s from './Me.module.css';

type KindFilter = 'all' | 'branch' | 'atm' | 'cdm';
const KIND_KEY: Record<Branch['kind'], StringKey> = { branch: 'br.k.branch', atm: 'br.k.atm', cdm: 'br.k.cdm' };
const SHAPE: Record<Branch['kind'], string> = { branch: s.sq!, atm: s.ci!, cdm: s.di! };
const MARK: Record<Branch['kind'], string> = { branch: 'B', atm: 'A', cdm: 'D' };

export default function BranchesPage() {
  const { t } = useI18n();
  const q = useQuery(['branches'], (r) => r.listBranches());
  const meta = useQuery(['meta'], (r) => r.getMeta());
  return (
    <div>
      <PageHeader title={t('br.title')} lead={t('br.lead')} />
      <Async q={q}>{(all) => <Body all={all} today={meta.data?.today ?? '2026-12-24'} nowLocal={meta.data?.nowLocal ?? '2026-12-24T09:30:00+05:30'} />}</Async>
    </div>
  );
}

function Body({ all, today, nowLocal }: { all: Branch[]; today: string; nowLocal: string }) {
  const { t } = useI18n();
  const [kind, setKind] = useState<KindFilter>('all');
  const [open, setOpen] = useState(false);
  const [text, setText] = useState('');
  const [sel, setSel] = useState<string>(all[0]?.id ?? '');
  const weekday = weekdayOf(today); const minute = Number(nowLocal.slice(11, 13)) * 60 + Number(nowLocal.slice(14, 16));
  const project = useMemo(() => makeProjector(all), [all]);
  const placed = useMemo(() => { const pts = spread(all.map((x) => project(x))); return new Map(all.map((b, i) => [b.id, pts[i]!])); }, [all, project]);
  const states = useMemo(() => new Map(all.map((b) => [b.id, openNow(b.hours, weekday, minute)])), [all, weekday, minute]);
  const shown = all.filter((b) => (kind === 'all' || b.kind === kind) && (!open || states.get(b.id)!.open) && (!text.trim() || `${b.name} ${b.address} ${b.city}`.toLowerCase().includes(text.trim().toLowerCase())));
  const current = all.find((b) => b.id === sel);
  const road = all.filter((b) => b.address.includes('Galle Road')).sort((a, b) => b.lat - a.lat).map((b) => placed.get(b.id)!);
  const hq = all.find((b) => b.source === 'public');

  return (
    <div className={s.stackWide}>
      <div className={s.rowBetween}>
        <Segmented<KindFilter> label={t('br.kind')} value={kind} onChange={setKind} options={[{ value: 'all', label: t('br.k.all') }, { value: 'branch', label: t('br.k.branches') }, { value: 'atm', label: t('br.k.atms') }, { value: 'cdm', label: t('br.k.cdms') }]} />
        <div style={{ flex: '0 1 16rem' }}><Field label={t('br.search')}><Input type="search" value={text} autoComplete="off" onChange={(e) => setText(e.target.value)} /></Field></div>
        <div style={{ minWidth: '14rem' }}><Switch label={t('br.openNow')} hint={t('br.clock', { time: nowLocal.slice(11, 16) })} checked={open} onChange={setOpen} /></div>
      </div>
      <div className={s.cols} style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(min(100%, 22rem), 1fr))' }}>
        <div className={s.section}>
          <div className={s.mapBox}>
            <svg className={s.mapSvg} viewBox="0 0 100 100" preserveAspectRatio="none" role="img" aria-label={t('br.mapAlt', { n: shown.length })}>
              <defs><pattern id="sea" width="3" height="3" patternUnits="userSpaceOnUse"><path d="M0 1.5 Q0.75 0.5 1.5 1.5 T3 1.5" fill="none" stroke="var(--c-control-border)" strokeWidth="0.15" /></pattern></defs>
              <path d="M0 0 L38 0 Q36 30 30 48 Q26 66 18 100 L0 100 Z" fill="var(--c-surface-alt)" />
              <path d="M0 0 L38 0 Q36 30 30 48 Q26 66 18 100 L0 100 Z" fill="url(#sea)" />
              <path d="M38 0 Q36 30 30 48 Q26 66 18 100" fill="none" stroke="var(--c-text-muted)" strokeWidth="0.5" />
              {[25, 50, 75].map((g) => <g key={g}><line x1={g} x2={g} y1="0" y2="100" stroke="var(--c-border)" strokeWidth="0.2" /><line y1={g} y2={g} x1="0" x2="100" stroke="var(--c-border)" strokeWidth="0.2" /></g>)}
              {road.length > 1 && <polyline points={road.map((p) => `${p.x},${p.y}`).join(' ')} fill="none" stroke="var(--c-text-muted)" strokeWidth="0.9" strokeDasharray="2 1.2" />}
            </svg>
            <span className={s.pinLabel} style={{ left: '14%', top: '40%', fontStyle: 'italic', color: 'var(--c-text-muted)' }} aria-hidden>{t('br.sea')}</span>
            {shown.map((b) => {
              const p = placed.get(b.id)!; const st = states.get(b.id)!; const on = b.id === sel;
              return (
                <button key={b.id} type="button" className={`${s.pin} ${st.open ? s.pinOpen : ''} ${on ? s.pinSel : ''}`} style={{ left: `${p.x}%`, top: `${p.y}%` }} aria-pressed={on} aria-label={`${b.name}. ${t(KIND_KEY[b.kind])}. ${st.open ? t('br.open') : t('br.closed')}`} onClick={() => setSel(b.id)}>
                  <span className={`${s.pinShape} ${SHAPE[b.kind]}`}><span aria-hidden>{MARK[b.kind]}</span></span>
                </button>
              );
            })}
          </div>
          <p className={s.legend}>
            <span className={s.legendItem}><Building2 size={14} aria-hidden />B {t('br.k.branch')}</span><span className={s.legendItem}><Banknote size={14} aria-hidden />A {t('br.k.atm')}</span><span className={s.legendItem}><Landmark size={14} aria-hidden />D {t('br.k.cdm')}</span>
            <span className={s.legendItem}>{t('br.legendOpen')}</span>
          </p>
          <p className={s.fine}>{t('br.mapNote')}</p>
        </div>

        <div className={s.section}>
          {current && (
            <div className={s.contact} aria-live="polite">
              <p className={s.itemTitle} style={{ fontSize: 'var(--fs-lead)' }}>{current.name}</p>
              <p className={s.itemMeta}>
                <span className={`${s.tag} ${states.get(current.id)!.open ? s.tagGood : s.tagWarn}`}>{states.get(current.id)!.open ? t('br.open') : t('br.closed')}</span>
                <span>{states.get(current.id)!.label}</span>
              </p>
              <dl className={s.dl}><dt>{t('br.address')}</dt><dd>{current.address}{current.source === 'public' ? ` · ${t('br.public')}` : ` · ${t('common.demo')}`}</dd><dt>{t('br.hours')}</dt><dd>{current.hours}</dd><dt>{t('br.services')}</dt><dd>{current.services.join(', ')}</dd></dl>
            </div>
          )}
          {shown.length === 0 ? <EmptyState title={t('br.noneTitle')}>{t('br.noneBody')}</EmptyState> : (
            <ul className={s.plain} aria-label={t('br.title')}>
              {shown.map((b) => {
                const st = states.get(b.id)!;
                return (
                  <li key={b.id} className={s.item}>
                    <button type="button" className={s.linkBtn} style={{ textAlign: 'start', textDecoration: 'none', color: 'var(--c-text)', fontWeight: 500 }} aria-pressed={b.id === sel} onClick={() => setSel(b.id)}>{b.name}</button>
                    <p className={s.itemMeta}><span className={s.tag}>{t(KIND_KEY[b.kind])}</span><span className={`${s.tag} ${st.open ? s.tagGood : ''}`}>{st.open ? t('br.open') : t('br.closed')}</span><span>{b.city}</span></p>
                  </li>
                );
              })}
            </ul>
          )}
        </div>
      </div>
      {hq && <Note title={t('br.hqTitle')}>{t('br.hqBody', { address: hq.address })}</Note>}
    </div>
  );
}
