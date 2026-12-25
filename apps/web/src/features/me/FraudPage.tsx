import { Phone } from 'lucide-react';
import { LinkButton, PageHeader, SectionHeader } from '../../design';
import { useQuery } from '../../data/query';
import { paths } from '../../app/routes';
import { useI18n } from '../../i18n';
import { Async, Note } from './parts';
import s from './Me.module.css';

export default function FraudPage() {
  const { t } = useI18n();
  const q = useQuery(['help'], (r) => r.getHelp());
  return (
    <div>
      <PageHeader title={t('fraud.title')} lead={t('fraud.lead')} breadcrumb={[{ label: t('help.title'), to: paths.me.help() }, { label: t('fraud.title') }]} />
      <div className={s.stack}>
        <Note tone="err" title={t('fraud.nowTitle')}>{t('fraud.nowBody')}</Note>
        <Async q={q}>{(h) => (
          <div className={s.cols}>
            <div className={s.contact}><p><strong>{t('help.cardLine')}</strong></p><a className={s.bigLink} href={`tel:${h.contacts.cardHotline.replace(/[^\d+]/g, '')}`}><Phone size={20} aria-hidden />{h.contacts.cardHotline}</a></div>
            <div className={s.contact}><p><strong>{t('help.callCentre')}</strong></p><a className={s.bigLink} href={`tel:${h.contacts.callCentre.replace(/[^\d+]/g, '')}`}><Phone size={20} aria-hidden />{h.contacts.callCentre}</a><p className={s.fine}>{t('help.always')}</p></div>
          </div>
        )}</Async>
        <ol className={s.steps} aria-label={t('fraud.title')}>
          <li className={s.step}><div><h3>{t('fraud.s1')}</h3><p>{t('fraud.s1b')}</p><p style={{ marginTop: 8 }}><LinkButton to={paths.cards()} variant="primary" size="sm">{t('fraud.s1cta')}</LinkButton></p></div></li>
          <li className={s.step}><div><h3>{t('fraud.s2')}</h3><p>{t('fraud.s2b')}</p></div></li>
          <li className={s.step}><div><h3>{t('fraud.s3')}</h3><p>{t('fraud.s3b')}</p><p style={{ marginTop: 8 }}><LinkButton to={paths.me.devices()} variant="secondary" size="sm">{t('fraud.s3cta')}</LinkButton></p></div></li>
          <li className={s.step}><div><h3>{t('fraud.s4')}</h3><p>{t('fraud.s4b')}</p><p style={{ marginTop: 8 }}><LinkButton to={paths.me.security()} variant="secondary" size="sm">{t('fraud.s4cta')}</LinkButton></p></div></li>
          <li className={s.step}><div><h3>{t('fraud.s5')}</h3><p>{t('fraud.s5b')}</p></div></li>
        </ol>
        <div className={s.section}>
          <SectionHeader title={t('fraud.never')} />
          <ul style={{ display: 'grid', gap: 'var(--s-sm)', paddingInlineStart: '1.25rem', listStyle: 'disc', maxWidth: 'var(--measure)' }}>
            <li>{t('fraud.n1')}</li><li>{t('fraud.n2')}</li><li>{t('fraud.n3')}</li><li>{t('fraud.n4')}</li>
          </ul>
        </div>
        <p className={s.fine}>{t('fraud.demo')}</p>
      </div>
    </div>
  );
}
