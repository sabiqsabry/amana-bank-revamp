// Display preferences live in app/prefs.tsx; format and Hijri choices live in the Me store. Both are device-local.
import { Link } from 'react-router';
import { Field, LinkButton, Money, PageHeader, Segmented, SectionHeader, Switch, Workspace } from '../../design';
import { usePrefs } from '../../app/prefs';
import { paths } from '../../app/routes';
import { useQuery } from '../../data/query';
import { formatDate } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { Lang, TextSize, Theme } from '../../domain/models';
import { LANGUAGES, useT, useLang } from '../../i18n';
import { useMePrefs, type MePrefs } from './logic/store';
import s from './Me.module.css';

const SAMPLE = 148693542;
/** Lakh grouping (14,86,935.42) as an alternative to the default 1,486,935.42. */
export function lakh(minor: number): string {
  const whole = Math.floor(minor / 100), cents = String(minor % 100).padStart(2, '0');
  const str = String(whole); const last3 = str.slice(-3); const rest = str.slice(0, -3);
  return `${rest ? `${rest.replace(/\B(?=(\d{2})+(?!\d))/g, ',')},` : ''}${last3}.${cents}`;
}
const dateSample = (ymd: string, f: MePrefs['dateFormat'], lang: Lang) => f === 'iso' ? ymd : f === 'slash' ? ymd.split('-').reverse().join('/') : formatDate(ymd, lang);

export default function SettingsPage() {
  const t = useT(); const lang = useLang();
  const { prefs, set } = usePrefs();
  const [me, setMe] = useMePrefs();
  const meta = useQuery(['meta'], (r) => r.getMeta());
  const today = meta.data?.today ?? '2026-12-24';
  return (
    <div>
      <PageHeader title={t('set.title')} lead={t('set.saved')} />
      <Workspace className={`${s.wsCompact} ${s.wsSettings}`} detailLabel={t('set.title')} contextLabel={t('ctx.set.title')} narrowContext="stack"
        context={(
          <div className={s.stackWide}>
            <SectionHeader title={t('ctx.set.title')} note={t('ctx.set.lead')} level={2} />
            <div className={s.previewCard} aria-live="polite">
              <p className={s.label}>{t('ctx.set.balance')}</p>
              <Money minor={SAMPLE} size="lead" />
              {prefs.hideBalances && <p className={s.fine}>{t('ctx.set.hidden')}</p>}
              <p className={s.fine}>{t('ctx.set.profit')}</p>
              <p className={s.row}>
                <span>{t('ctx.set.today')}: {dateSample(today, me.dateFormat, lang)}</span>
                {me.hijri && meta.data ? <span className={s.tag}>{meta.data.hijriLabel} · {t('set.approx')}</span> : <span className={s.fine}>{t('ctx.set.hijriOff')}</span>}
              </p>
              {!prefs.hideBalances && <p className={s.fine}>{t('set.numberFormat')}: LKR {me.numberFormat === 'lakh' ? lakh(SAMPLE) : formatMoney(SAMPLE, { currency: false })}</p>}
            </div>
            <p className={s.fine}>{t('ctx.set.device')}</p>
          </div>
        )}
        detail={(
      <div style={{ display: 'grid', gap: '2rem', maxWidth: '38rem' }}>
        <SectionHeader title={t('set.display')} />
        <Field label={t('set.theme')}>
          <Segmented<Theme> label={t('set.theme')} value={prefs.theme} onChange={(theme) => set({ theme })} options={[{ value: 'system', label: t('shell.themeSystem') }, { value: 'light', label: t('shell.themeLight') }, { value: 'dark', label: t('shell.themeDark') }]} />
        </Field>
        <Field label={t('set.language')} hint={t('common.translationNote')}>
          <Segmented<Lang> label={t('set.language')} value={prefs.language} onChange={(language) => set({ language })} options={LANGUAGES.map((l) => ({ value: l.id, label: l.native, ariaLabel: l.label }))} />
        </Field>
        <Field label={t('set.textSize')}>
          <Segmented<TextSize> label={t('set.textSize')} value={prefs.textSize} onChange={(textSize) => set({ textSize })} options={[{ value: 'default', label: t('set.textDefault') }, { value: 'large', label: t('set.textLarge') }, { value: 'larger', label: t('set.textLarger') }]} />
        </Field>
        <Switch label={t('set.reduceMotion')} hint={t('set.reduceMotionHint')} checked={prefs.reduceMotion} onChange={(reduceMotion) => set({ reduceMotion })} />
        <Switch label={t('set.hideBalances')} hint={t('set.hideBalancesHint')} checked={prefs.hideBalances} onChange={(hideBalances) => set({ hideBalances })} />

        <SectionHeader title={t('set.formats')} note={t('set.formatsNote')} />
        <Switch label={t('set.hijri')} hint={t('set.hijriHint')} checked={me.hijri} onChange={(hijri) => setMe({ hijri })} />
        <p className={s.row} style={{ minHeight: '1.5rem' }} aria-live="polite">
          <span>{formatDate(today, lang)}</span>{me.hijri && meta.data && <span className={s.tag}>{meta.data.hijriLabel} · {t('set.approx')}</span>}
        </p>
        <Field label={t('set.dateFormat')}>
          <Segmented<MePrefs['dateFormat']> label={t('set.dateFormat')} value={me.dateFormat} onChange={(dateFormat) => setMe({ dateFormat })} options={[{ value: 'dmy', label: dateSample(today, 'dmy', lang) }, { value: 'slash', label: dateSample(today, 'slash', lang) }, { value: 'iso', label: dateSample(today, 'iso', lang) }]} />
        </Field>
        <Field label={t('set.numberFormat')} hint={t('set.previewOnly')}>
          <Segmented<MePrefs['numberFormat']> label={t('set.numberFormat')} value={me.numberFormat} onChange={(numberFormat) => setMe({ numberFormat })} options={[{ value: 'intl', label: formatMoney(SAMPLE, { currency: false }) }, { value: 'lakh', label: lakh(SAMPLE) }]} />
        </Field>
        <p className={s.fine}>{t('set.previewLine', { date: dateSample(today, me.dateFormat, lang), amount: `LKR ${me.numberFormat === 'lakh' ? lakh(SAMPLE) : formatMoney(SAMPLE, { currency: false })}` })}</p>

        <SectionHeader title={t('set.more')} />
        <div className={s.row}>
          <LinkButton to={paths.me.notifications()} variant="secondary">{t('set.toNotifications')}</LinkButton>
          <LinkButton to={paths.me.security()} variant="secondary">{t('set.toSecurity')}</LinkButton>
          <LinkButton to={paths.me.privacy()} variant="secondary">{t('priv.title')}</LinkButton>
        </div>
        <p className={s.fine}>{t('priv.only')} <Link to={paths.me.privacy()}>{t('set.privacyLink')}</Link></p>
      </div>
        )} />
    </div>
  );
}
