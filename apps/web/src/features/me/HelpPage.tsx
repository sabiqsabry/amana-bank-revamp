import { useMemo, useState, type FormEvent } from 'react';
import { Link } from 'react-router';
import { MessageSquare, Phone, ShieldAlert, Smartphone } from 'lucide-react';
import { Button, EmptyState, Field, Input, LinkButton, PageHeader, Segmented, SectionHeader, Select, Textarea, useToast } from '../../design';
import { useQuery } from '../../data/query';
import { paths } from '../../app/routes';
import { useI18n, type StringKey } from '../../i18n';
import { Async, Note } from './parts';
import s from './Me.module.css';

const CAT: Record<string, StringKey> = { profit: 'help.cat.profit', financing: 'help.cat.financing', zakat: 'help.cat.zakat', cards: 'help.cat.cards', payments: 'help.cat.payments', settings: 'help.cat.settings', help: 'help.cat.help' };
const tel = (n: string) => `tel:${n.replace(/[^\d+]/g, '')}`;

function SecureMessage() {
  const { t } = useI18n();
  const toast = useToast();
  const [topic, setTopic] = useState('payments'); const [text, setText] = useState(''); const [err, setErr] = useState<string | null>(null); const [ref, setRef] = useState<string | null>(null);
  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (text.trim().length < 10) { setErr(t('help.msgShort')); return; }
    if (/\b\d{6}\b/.test(text) || /\b\d{13,19}\b/.test(text)) { setErr(t('help.msgSecret')); return; }
    const r = `MSG-${(text.length * 7919 + 26122).toString(36).toUpperCase().padStart(5, '0')}`;
    setRef(r); setText(''); setErr(null); toast.push({ title: t('help.msgSent'), body: r, tone: 'success' });
  };
  return (
    <form onSubmit={submit} className={s.pwWrap} noValidate>
      <Field label={t('help.msgTopic')}><Select value={topic} onChange={(e) => setTopic(e.target.value)}>{Object.entries(CAT).map(([k, v]) => <option key={k} value={k}>{t(v)}</option>)}</Select></Field>
      <Field label={t('help.msgText')} hint={t('help.msgHint')} error={err}><Textarea rows={4} value={text} onChange={(e) => { setText(e.target.value); setErr(null); }} /></Field>
      <div className={s.row}><Button type="submit" variant="primary">{t('help.msgSend')}</Button></div>
      {ref && <Note title={t('help.msgRef', { ref })}>{t('help.msgAfter')}</Note>}
      <p className={s.fine}>{t('help.msgDemo')}</p>
    </form>
  );
}

export default function HelpPage() {
  const { t, lang } = useI18n();
  const q = useQuery(['help'], (r) => r.getHelp());
  const [search, setSearch] = useState(''); const [cat, setCat] = useState('all');
  return (
    <div>
      <PageHeader title={t('help.title')} lead={t('help.lead')} />
      <Async q={q}>{(h) => <HelpBody h={h} t={t} lang={lang} search={search} setSearch={setSearch} cat={cat} setCat={setCat} />}</Async>
    </div>
  );
}

type Help = Awaited<ReturnType<ReturnType<typeof import('../../data/context').useRepo>['getHelp']>>;
function HelpBody({ h, t, lang, search, setSearch, cat, setCat }: { h: Help; t: ReturnType<typeof useI18n>['t']; lang: 'en' | 'si' | 'ta'; search: string; setSearch: (v: string) => void; cat: string; setCat: (v: string) => void }) {
  const c = h.contacts;
  const cats = useMemo(() => ['all', ...Array.from(new Set(h.faqs.map((f) => f.category)))], [h.faqs]);
  const shown = useMemo(() => {
    const needle = search.trim().toLowerCase();
    return h.faqs.filter((f) => (cat === 'all' || f.category === cat) && (!needle || `${f.q[lang] ?? f.q.en} ${f.a[lang] ?? f.a.en}`.toLowerCase().includes(needle)));
  }, [h.faqs, search, cat, lang]);
  return (
    <div className={s.stackWide}>
      <Note tone="err" title={t('help.fraudTitle')}>{t('help.fraudBody')} <LinkButton to={paths.me.fraud()} variant="primary" size="sm" icon={<ShieldAlert size={16} aria-hidden />}>{t('help.fraudCta')}</LinkButton></Note>

      <div className={s.section}>
        <SectionHeader title={t('help.contact')} note={c.note} />
        <div className={s.cols}>
          <div className={s.contact}><p className={s.row}><Phone size={18} aria-hidden /><strong>{t('help.callCentre')}</strong></p><a className={s.bigLink} href={tel(c.callCentre)}>{c.callCentre}</a><p className={s.fine}>{c.callCentreHours === '24 hours' ? t('help.always') : c.callCentreHours}</p></div>
          <div className={s.contact}><p className={s.row}><Smartphone size={18} aria-hidden /><strong>{t('help.whatsapp')}</strong></p><p className={s.bigLink}>{c.whatsapp}</p><p className={s.fine}>{t('help.whatsappNote')}</p></div>
          <div className={s.contact}><p className={s.row}><ShieldAlert size={18} aria-hidden /><strong>{t('help.cardLine')}</strong></p><a className={s.bigLink} href={tel(c.cardHotline)}>{c.cardHotline}</a><p className={s.fine}>{t('help.cardLineNote')}</p></div>
        </div>
        <p className={s.fine}>{c.ombudsmanNote}</p>
      </div>

      <div className={s.section}>
        <SectionHeader title={t('help.faq')} note={t('help.faqNote')} />
        <div className={s.rowBetween}>
          <div style={{ flex: '1 1 18rem', maxWidth: '26rem' }}><Field label={t('help.search')}><Input type="search" value={search} autoComplete="off" onChange={(e) => setSearch(e.target.value)} /></Field></div>
          <Segmented<string> label={t('help.category')} value={cat} onChange={setCat} options={cats.map((k) => ({ value: k, label: k === 'all' ? t('help.cat.all') : t(CAT[k] ?? 'help.cat.help') }))} />
        </div>
        <p className="sr-only" role="status">{t('help.results', { n: shown.length })}</p>
        {shown.length === 0 ? <EmptyState title={t('help.noneTitle')} action={<Button variant="secondary" onClick={() => { setSearch(''); setCat('all'); }}>{t('help.clear')}</Button>}>{t('help.noneBody')}</EmptyState> : (
          <div style={{ maxWidth: '52rem' }}>
            {shown.map((f) => <details key={f.id} className={s.faq}><summary>{f.q[lang] ?? f.q.en}</summary><p>{f.a[lang] ?? f.a.en}</p></details>)}
          </div>
        )}
        {lang !== 'en' && <p className={s.fine}>{t('common.translationNote')}</p>}
      </div>

      <div className={s.section}>
        <SectionHeader title={t('help.message')} note={t('help.messageNote')} />
        <div className={s.narrow}><SecureMessage /></div>
        <p className={s.fine}><MessageSquare size={14} aria-hidden style={{ display: 'inline', verticalAlign: '-2px' }} /> <Link to={paths.me.branches()}>{t('help.branchLink')}</Link></p>
      </div>
    </div>
  );
}
