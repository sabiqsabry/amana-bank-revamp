// CARDS: Visa debit card art, freeze/unfreeze with confirm, controls, daily limits with validation, spent-today meters,
// show details after re-authentication, simulated PIN change, and the report lost/stolen flow with its consequences spelled out.
import { useEffect, useId, useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { Ban, Eye, KeyRound, Snowflake } from 'lucide-react';
import { paths } from '../../app/routes';
import { isRepoError } from '../../data/errors';
import { useMutation, useQuery } from '../../data/query';
import { spentMeter, validateCardLimit } from '../../domain/cards';
import { formatDateTime } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { Card, CardControlKey } from '../../domain/models';
import type { CardReveal } from '../../domain/servicing';
import { AmountInput, Button, ContractChip, EmptyState, ErrorState, Field, LoadingRegion, Money, PageHeader, SectionHeader, Segmented, Skeleton, Switch, Workspace, cx, useToast } from '../../design';
import { issueText, useI18n } from '../../i18n';
import { TxnTable } from '../accounts/TxnTable';
import { CardArt, type CardState } from './CardArt';
import { FreezeDialog, LostDialog, PinDialog, RevealDialog } from './CardDialogs';
import s from './cards.module.css';

function SpendMeter({ label, spent, limit }: { label: string; spent: number; limit: number }) {
  const { t } = useI18n();
  const id = useId();
  const m = spentMeter(spent, limit);
  const text = t('cd.meterText', { spent: formatMoney(spent), limit: formatMoney(limit), left: formatMoney(m.remainingMinor) });
  return (
    <div className={s.meterWrap}>
      <div className={s.meterHead}><span id={id}>{label}</span><span className={s.meterNums}><Money minor={spent} size="small" /> <span className={s.of}>{t('cd.of')}</span> <Money minor={limit} size="small" /></span></div>
      <div role="meter" aria-labelledby={id} aria-valuemin={0} aria-valuemax={Math.max(limit, 1)} aria-valuenow={Math.min(spent, Math.max(limit, 1))} aria-valuetext={text} className={cx(s.meter, s[`m-${m.state}`])}>
        <span style={{ width: `${m.pct}%` }} />
      </div>
      <p className={s.meterFoot}>{m.state === 'full' ? t('cd.limitReached') : t('cd.leftToday', { left: formatMoney(m.remainingMinor) })}</p>
    </div>
  );
}

function Limits({ card, disabled }: { card: Card; disabled: boolean }) {
  const { t } = useI18n();
  const toast = useToast();
  const [v, setV] = useState<{ atm: number | null; pos: number | null }>({ atm: card.limits.atmDailyUserMinor, pos: card.limits.posDailyUserMinor });
  const [touched, setTouched] = useState({ atm: false, pos: false });
  const save = useMutation((r, input: { atm: number; pos: number }) => r.setCardLimits(card.id, { atmDailyUserMinor: input.atm, posDailyUserMinor: input.pos }));
  const dirty = v.atm !== card.limits.atmDailyUserMinor || v.pos !== card.limits.posDailyUserMinor;
  useEffect(() => { setV({ atm: card.limits.atmDailyUserMinor, pos: card.limits.posDailyUserMinor }); setTouched({ atm: false, pos: false }); }, [card.limits.atmDailyUserMinor, card.limits.posDailyUserMinor]);
  const atmIssue = validateCardLimit('atm', v.atm, card.limits), posIssue = validateCardLimit('pos', v.pos, card.limits);
  const submit = async () => {
    setTouched({ atm: true, pos: true });
    if (atmIssue || posIssue || v.atm == null || v.pos == null) return;
    const r = await save.mutate({ atm: v.atm, pos: v.pos });
    if (r) toast.push({ title: t('cd.limitsSaved'), tone: 'success' });
  };
  return (
    <form className={s.limits} onSubmit={(e) => { e.preventDefault(); void submit(); }} noValidate>
      <div className={s.limitRow}>
        <SpendMeter label={t('cd.atmToday')} spent={card.limits.atmSpentTodayMinor} limit={card.limits.atmDailyUserMinor} />
        <Field label={t('cd.atmLimit')} hint={t('cd.bankMax', { max: formatMoney(card.limits.atmDailyBankMaxMinor, { decimals: false }) })} error={touched.atm && atmIssue ? issueText(t, atmIssue) : undefined}>
          <AmountInput valueMinor={v.atm} onChange={(m) => setV((x) => ({ ...x, atm: m }))} onBlur={() => setTouched((x) => ({ ...x, atm: true }))} disabled={disabled} />
        </Field>
      </div>
      <div className={s.limitRow}>
        <SpendMeter label={t('cd.posToday')} spent={card.limits.posSpentTodayMinor} limit={card.limits.posDailyUserMinor} />
        <Field label={t('cd.posLimit')} hint={t('cd.bankMax', { max: formatMoney(card.limits.posDailyBankMaxMinor, { decimals: false }) })} error={touched.pos && posIssue ? issueText(t, posIssue) : undefined}>
          <AmountInput valueMinor={v.pos} onChange={(m) => setV((x) => ({ ...x, pos: m }))} onBlur={() => setTouched((x) => ({ ...x, pos: true }))} disabled={disabled} />
        </Field>
      </div>
      {!!save.error && <p role="alert" className={s.bad}>{isRepoError(save.error) ? save.error.message : t('cd.saveError')}</p>}
      <div className={s.formActions}>
        <Button type="submit" variant="primary" loading={save.isPending} disabled={disabled || !dirty}>{t('cd.saveLimits')}</Button>
        <Button variant="quiet" disabled={!dirty || disabled} onClick={() => { setV({ atm: card.limits.atmDailyUserMinor, pos: card.limits.posDailyUserMinor }); setTouched({ atm: false, pos: false }); save.reset(); }}>{t('cd.undo')}</Button>
      </div>
    </form>
  );
}

export default function CardsPage() {
  const { t, lang } = useI18n();
  const toast = useToast();
  const navigate = useNavigate();
  const cards = useQuery(['cards'], (r) => r.listCards());
  const [pick, setPick] = useState<string | null>(null);
  const card = cards.data?.find((c) => c.id === pick) ?? cards.data?.[0];
  const svc = useQuery(['cardService', card?.id], (r) => r.getCardService(card!.id), { enabled: !!card });
  const acct = useQuery(['account', card?.accountId], (r) => r.getAccount(card!.accountId), { enabled: !!card });
  const activity = useQuery(['txns', 'cards', card?.accountId], (r) => r.queryTransactions({ accountId: card!.accountId, rails: ['CARD_POS', 'CARD_ATM'], limit: 6 }), { enabled: !!card });
  const [dlg, setDlg] = useState<null | 'freeze' | 'reveal' | 'pin' | 'lost'>(null);
  const [reveal, setReveal] = useState<CardReveal | null>(null);
  const [busyKey, setBusyKey] = useState<string | null>(null);

  const freeze = useMutation((r, v: { id: string; frozen: boolean }) => r.setCardFrozen(v.id, v.frozen));
  const control = useMutation((r, v: { id: string; key: CardControlKey; on: boolean }) => r.setCardControl(v.id, v.key, v.on));
  const blocked = !!svc.data?.block;
  const state: CardState = blocked ? 'blocked' : card?.frozen ? 'frozen' : 'active';
  const locked = state !== 'active';

  const doFreeze = async () => {
    if (!card) return;
    const next = !card.frozen;
    const r = await freeze.mutate({ id: card.id, frozen: next });
    if (r) { setDlg(null); toast.push({ title: next ? t('cd.frozenToast') : t('cd.unfrozenToast'), tone: 'success' }); }
    else toast.push({ title: t('cd.freezeFailed'), body: t('cd.nothingChanged'), tone: 'error' });
  };
  const toggle = async (key: CardControlKey, on: boolean) => {
    if (!card) return;
    setBusyKey(key);
    const r = await control.mutate({ id: card.id, key, on });
    setBusyKey(null);
    if (!r) toast.push({ title: t('cd.controlFailed'), body: t('cd.nothingChanged'), tone: 'error' });
  };

  const controlsList: { key: CardControlKey; label: string; hint: string }[] = [
    { key: 'online', label: t('cd.online'), hint: t('cd.onlineHint') },
    { key: 'overseas', label: t('cd.overseas'), hint: t('cd.overseasHint') },
    { key: 'contactless', label: t('cd.contactless'), hint: t('cd.contactlessHint') },
    { key: 'atm', label: t('cd.atm'), hint: t('cd.atmHint') },
  ];

  const header = <PageHeader title={t('cd.title')} lead={t('cd.lead')} />;
  if (cards.isLoading) return <div>{header}<LoadingRegion label={t('common.loading')}><Skeleton h="14rem" w="min(26rem, 100%)" radius="1.25rem" /><Skeleton h="6rem" /></LoadingRegion></div>;
  if (cards.error) return <div>{header}<ErrorState error={cards.error} onRetry={() => void cards.refetch()} /></div>;
  if (!card) return <div>{header}<EmptyState title={t('cd.noCards')}>{t('cd.noCardsBody')}</EmptyState></div>;

  const detail = (
    <div className={s.stack}>
      {cards.data!.length > 1 && <Segmented label={t('cd.title')} value={card.id} onChange={setPick} options={cards.data!.map((c) => ({ value: c.id, label: `•••• ${c.last4}` }))} />}
      <section className={s.hero} aria-label={t('cd.cardLabel')}>
        <CardArt card={card} state={state} revealed={reveal} />
        <div className={s.heroSide}>
          <p className={s.status} role="status">
            <b>{state === 'blocked' ? t('cd.blocked') : state === 'frozen' ? t('cd.frozen') : t('cd.active')}</b>
            <span>{state === 'blocked' ? t('cd.blockedLine') : state === 'frozen' ? t('cd.frozenLine') : t('cd.activeLine')}</span>
          </p>
          <p className={s.chargedTo}>{t('cd.chargedTo')} <Link to={acct.data ? paths.accounts.detail(acct.data.id) : paths.accounts.list()}>{acct.data?.name ?? '…'}</Link> {acct.data?.contractIds.map((c) => <ContractChip key={c} id={c} size="sm" />)}</p>
          <div className={s.actions}>
            {!blocked && <Button variant={card.frozen ? 'primary' : 'secondary'} icon={<Snowflake size={16} aria-hidden />} onClick={() => setDlg('freeze')}>{card.frozen ? t('cd.unfreeze') : t('cd.freeze')}</Button>}
            <Button icon={<Eye size={16} aria-hidden />} disabled={locked} onClick={() => setDlg('reveal')}>{t('cd.showDetails')}</Button>
            <Button icon={<KeyRound size={16} aria-hidden />} disabled={blocked} onClick={() => setDlg('pin')}>{t('cd.changePin')}</Button>
            {!blocked && <Button variant="quiet" className={s.danger} icon={<Ban size={16} aria-hidden />} onClick={() => setDlg('lost')}>{t('cd.reportLost')}</Button>}
          </div>
          {locked && !blocked && <p className={s.fine}>{t('cd.lockedNote')}</p>}
          {svc.data?.pinChangedAt && <p className={s.fine}>{t('cd.pinChanged', { when: formatDateTime(svc.data.pinChangedAt, lang) })}</p>}
        </div>
      </section>

      {blocked && svc.data?.block && (
        <section className={s.blockedBox} aria-label={t('cd.blocked')}>
          <h2 className={s.h3}>{t('cd.blockedHead')}</h2>
          <p>{t('cd.blockedBody', { ref: svc.data.block.reference, date: svc.data.block.replacementBy })}</p>
          <p className={s.fine}>{t('cd.hotline')}: <a href={`tel:${card.hotline.replace(/\s/g, '')}`}>{card.hotline}</a></p>
        </section>
      )}

      <section aria-labelledby="ctl-h" className={s.block}>
        <SectionHeader title={t('cd.controls')} id="ctl-h" note={locked ? t('cd.controlsLocked') : t('cd.controlsNote')} />
        <div className={s.switches}>
          {controlsList.map((c) => <Switch key={c.key} label={c.label} hint={c.hint} checked={card.controls[c.key]} disabled={locked || busyKey === c.key} onChange={(on) => void toggle(c.key, on)} />)}
        </div>
      </section>

      <section aria-labelledby="lim-h" className={s.block}>
        <SectionHeader title={t('cd.limits')} id="lim-h" note={t('cd.limitsNote')} />
        <Limits card={card} disabled={locked} />
      </section>

      <section aria-labelledby="act-h" className={s.block}>
        <SectionHeader title={t('cd.activity')} id="act-h" action={acct.data && <Link to={paths.accounts.history(acct.data.id, { search: 'card' })}>{t('common.viewAll')}</Link>} />
        {activity.isLoading ? <LoadingRegion label={t('common.loading')}><Skeleton h="4rem" /></LoadingRegion>
          : activity.error ? <ErrorState error={activity.error} onRetry={() => void activity.refetch()} compact />
          : !activity.data?.items.length ? <EmptyState title={t('cd.noActivity')} compact>{t('cd.noActivityBody')}</EmptyState>
          : <TxnTable rows={activity.data.items} lang={lang} caption={t('cd.activity')} onActivate={(x) => navigate(paths.accounts.receipt(x.id))} />}
      </section>
    </div>
  );

  const context = (
    <div className={s.ctx}>
      <p className={s.ctxName}>{card.productName}</p>
      <p className={s.ctxText}>{t('cd.debitExplain')}</p>
      <dl className={s.ctxFacts}>
        <dt>{t('cd.network')}</dt><dd>{card.network} {t('cd.debit')}</dd>
        <dt>{t('cd.issued')}</dt><dd>{card.issuedOn}</dd>
        <dt>{t('cd.expires')}</dt><dd>{card.expiry}</dd>
        <dt>{t('cd.hotline')}</dt><dd><a href={`tel:${card.hotline.replace(/\s/g, '')}`}>{card.hotline}</a></dd>
      </dl>
      <p className={s.ctxText}>{card.note}</p>
      <p className={s.ctxText}>{card.onlineEnableNote}</p>
      <p className={s.fine}>{t('cd.illustrative')}</p>
    </div>
  );

  return (
    <div>
      {header}
      <Workspace narrowContext="stack" detailLabel={t('cd.title')} contextLabel={t('cd.aboutCard')} contextTitle={t('cd.aboutCard')} contextButtonLabel={t('cd.aboutCard')} detail={detail} context={context} />
      <FreezeDialog card={card} open={dlg === 'freeze'} onClose={() => setDlg(null)} onConfirm={() => void doFreeze()} busy={freeze.isPending} />
      <RevealDialog card={card} open={dlg === 'reveal'} onClose={() => setDlg(null)} onRevealed={setReveal} />
      <PinDialog card={card} open={dlg === 'pin'} onClose={() => setDlg(null)} onDone={() => undefined} />
      <LostDialog card={card} open={dlg === 'lost'} onClose={() => setDlg(null)} onFreezeInstead={() => setTimeout(() => setDlg('freeze'), 0)} />
    </div>
  );
}
