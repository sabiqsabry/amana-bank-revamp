import { Fragment, useState } from 'react';
import { Button, Dialog, PageHeader, SectionHeader, useToast } from '../../design';
import { paths } from '../../app/routes';
import { useI18n } from '../../i18n';
import { ME_KEY, resetMePrefs } from './logic/store';
import { Note } from './parts';
import s from './Me.module.css';

/** Clears everything this prototype keeps on the device, then reloads so the in-memory demo data starts again. */
export function resetDemo(): void {
  try { resetMePrefs(); localStorage.removeItem('amana.prefs.v1'); localStorage.removeItem(ME_KEY); sessionStorage.clear(); } catch { /* ignore */ }
  window.location.assign('/sign-in?reason=reset');
}

export default function PrivacyPage() {
  const { t } = useI18n();
  const toast = useToast();
  const [ask, setAsk] = useState(false);
  const keys = [['amana.prefs.v1', 'priv.k.prefs'], [ME_KEY, 'priv.k.me'], ['amana.session.v1', 'priv.k.session']] as const;
  return (
    <div>
      <PageHeader title={t('priv.title')} lead={t('priv.lead')} breadcrumb={[{ label: t('set.title'), to: paths.me.settings() }, { label: t('priv.title') }]} />
      <div className={s.stack}>
        <Note title={t('priv.onlyTitle')}>{t('priv.only')}</Note>
        <div className={s.section}>
          <SectionHeader title={t('priv.stored')} />
          <dl className={s.dl}>{keys.map(([k, label]) => <Fragment key={k}><dt className="mono">{k}</dt><dd>{t(label)}</dd></Fragment>)}</dl>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('priv.notStored')} />
          <ul style={{ display: 'grid', gap: 'var(--s-sm)', paddingInlineStart: '1.25rem', listStyle: 'disc', maxWidth: 'var(--measure)' }}><li>{t('priv.n1')}</li><li>{t('priv.n2')}</li><li>{t('priv.n3')}</li><li>{t('priv.n4')}</li></ul>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('priv.reset')} note={t('priv.resetNote')} />
          <div><Button variant="destructive" onClick={() => setAsk(true)}>{t('priv.resetCta')}</Button></div>
        </div>
      </div>
      <Dialog open={ask} alert onClose={() => setAsk(false)} title={t('priv.confirmTitle')} description={t('priv.confirmBody')}
        actions={<><Button variant="secondary" onClick={() => setAsk(false)}>{t('common.cancel')}</Button><Button variant="destructive" onClick={() => { toast.push({ title: t('priv.done') }); resetDemo(); }}>{t('priv.resetCta')}</Button></>}><span /></Dialog>
    </div>
  );
}
